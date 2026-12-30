// Interoperability check between packages/wireguard and the real
// wireguard-go engine (github.com/tailscale/wireguard-go, the version pinned
// by tailscale.com v1.106.3), covering the classic Noise_IKpsk2 handshake
// and the hybrid Noise_IKhfs+psk2 (X25519 + ML-KEM-768) handshake in both
// directions, transport data both ways, tampering and mismatched settings.
//
// The Pion side is a line-driven program (../pion). It is Sans-IO and
// deterministic given its inputs, so every step replays the whole command
// history; all entropy comes from crypto/rand here.
//
//	go run . -pion /path/to/wireguard_interop [-vectors out.json]
package main

import (
	"bufio"
	"bytes"
	"crypto/rand"
	"encoding/binary"
	"encoding/hex"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"net"
	"net/netip"
	"os"
	"os/exec"
	"runtime"
	"strings"
	"sync"
	"time"

	"github.com/tailscale/wireguard-go/conn"
	"github.com/tailscale/wireguard-go/device"
	"github.com/tailscale/wireguard-go/tun/tuntest"
	"golang.org/x/crypto/blake2s"
	"golang.org/x/crypto/curve25519"
)

var pionBin string

// ---------------------------------------------------------------- Pion side

type pion struct {
	history []string
	start   time.Time
}

type result struct {
	tx, rx [][]byte
	status string
}

func (p *pion) now() int64 { return time.Since(p.start).Milliseconds() + 1 }

func (p *pion) call(format string, args ...any) result {
	p.history = append(p.history, fmt.Sprintf(format, args...))
	cmd := exec.Command(pionBin)
	cmd.Stdin = strings.NewReader(strings.Join(p.history, "\n") + "\n")
	cmd.Stderr = os.Stderr
	out, err := cmd.Output()
	if err != nil {
		panic(fmt.Sprintf("pion driver: %v", err))
	}
	var segments [][]string
	var cur []string
	sc := bufio.NewScanner(bytes.NewReader(out))
	sc.Buffer(make([]byte, 1<<20), 1<<24)
	for sc.Scan() {
		line := sc.Text()
		cur = append(cur, line)
		if strings.HasPrefix(line, "END ") {
			segments = append(segments, cur)
			cur = nil
		}
	}
	if len(segments) != len(p.history) {
		panic(fmt.Sprintf("pion driver answered %d of %d commands", len(segments), len(p.history)))
	}
	var r result
	for _, line := range segments[len(segments)-1] {
		switch {
		case strings.HasPrefix(line, "TX "):
			r.tx = append(r.tx, mustHex(line[3:]))
		case strings.HasPrefix(line, "RX "):
			r.rx = append(r.rx, mustHex(line[3:]))
		case strings.HasPrefix(line, "END "):
			r.status = line[4:]
		}
	}
	return r
}

func mustHex(s string) []byte {
	b, err := hex.DecodeString(s)
	if err != nil {
		panic(err)
	}
	return b
}

func random(n int) []byte {
	b := make([]byte, n)
	if _, err := rand.Read(b); err != nil {
		panic(err)
	}
	return b
}

type entropy struct {
	Index     uint32 `json:"index"`
	Ephemeral string `json:"ephemeral"`
	KemSeed   string `json:"kem_seed"`
}

func freshEntropy() entropy {
	var i [4]byte
	copy(i[:], random(4))
	return entropy{binary.LittleEndian.Uint32(i[:]) &^ (1 << 31), hex.EncodeToString(random(32)), hex.EncodeToString(random(64))}
}

func (e entropy) args() string { return fmt.Sprintf("%d %s %s", e.Index, e.Ephemeral, e.KemSeed) }

// ------------------------------------------------------------------ Go side

type endpoint struct{ ap netip.AddrPort }

func (e endpoint) ClearSrc()           {}
func (e endpoint) SrcToString() string { return "" }
func (e endpoint) DstToString() string { return e.ap.String() }
func (e endpoint) DstToBytes() []byte  { b, _ := e.ap.MarshalBinary(); return b }
func (e endpoint) DstIP() netip.Addr   { return e.ap.Addr() }
func (e endpoint) SrcIP() netip.Addr   { return netip.Addr{} }

// pipeBind is a conn.Bind whose datagrams are relayed to the Pion side.
type pipeBind struct {
	mu     sync.Mutex
	closed chan struct{}
	toGo   chan []byte
	fromGo chan []byte
	ep     endpoint
}

func newPipeBind() *pipeBind {
	return &pipeBind{toGo: make(chan []byte, 64), fromGo: make(chan []byte, 64),
		ep: endpoint{netip.MustParseAddrPort("192.0.2.2:51820")}}
}

func (b *pipeBind) Open(uint16) ([]conn.ReceiveFunc, uint16, error) {
	b.mu.Lock()
	b.closed = make(chan struct{})
	closed := b.closed
	b.mu.Unlock()
	fn := func(slab []byte, packets []conn.ReceivedPacket) (int, error) {
		select {
		case <-closed:
			return 0, net.ErrClosed
		case p := <-b.toGo:
			packets[0] = conn.ReceivedPacket{Size: copy(slab, p), Endpoint: b.ep}
			return 1, nil
		}
	}
	return []conn.ReceiveFunc{fn}, 51820, nil
}

func (b *pipeBind) Close() error {
	b.mu.Lock()
	defer b.mu.Unlock()
	if b.closed != nil {
		select {
		case <-b.closed:
		default:
			close(b.closed)
		}
	}
	return nil
}

func (b *pipeBind) SetMark(uint32) error { return nil }
func (b *pipeBind) BatchSize() int       { return 1 }
func (b *pipeBind) ParseEndpoint(s string) (conn.Endpoint, error) {
	ap, err := netip.ParseAddrPort(s)
	return endpoint{ap}, err
}
func (b *pipeBind) Send(bufs [][]byte, _ conn.Endpoint, offset int) error {
	for _, buf := range bufs {
		select {
		case b.fromGo <- append([]byte(nil), buf[offset:]...):
		default:
		}
	}
	return nil
}

type goSide struct {
	dev  *device.Device
	tun  *tuntest.ChannelTUN
	bind *pipeBind
}

func newGo(hybrid bool, priv, peer, psk []byte) *goSide {
	t := tuntest.NewChannelTUN()
	b := newPipeBind()
	d := device.NewDevice(t.TUN(), b, device.NewLogger(device.LogLevelError, "wireguard-go: "))
	cfg := fmt.Sprintf("private_key=%x\npublic_key=%x\npreshared_key=%x\nhybrid=%t\nendpoint=192.0.2.1:51820\nallowed_ip=10.0.0.0/8\n",
		priv, peer, psk, hybrid)
	if err := d.IpcSet(cfg); err != nil {
		panic(err)
	}
	if err := d.Up(); err != nil {
		panic(err)
	}
	return &goSide{d, t, b}
}

// next returns the next datagram wireguard-go sends, or nil after timeout.
func (g *goSide) next(timeout time.Duration) []byte {
	select {
	case p := <-g.bind.fromGo:
		return p
	case <-time.After(timeout):
		return nil
	}
}

// nextOfType skips other message types (for example handshake retries).
func (g *goSide) nextOfType(kind byte, timeout time.Duration) []byte {
	deadline := time.Now().Add(timeout)
	for time.Now().Before(deadline) {
		p := g.next(time.Until(deadline))
		if p != nil && p[0] == kind {
			return p
		}
	}
	return nil
}

func (g *goSide) lastHandshake() string {
	s, _ := g.dev.IpcGet()
	for _, line := range strings.Split(s, "\n") {
		if strings.HasPrefix(line, "last_handshake_time_sec=") {
			return strings.TrimPrefix(line, "last_handshake_time_sec=")
		}
	}
	return ""
}

func (g *goSide) close() { g.dev.Close() }

// ------------------------------------------------------------------ helpers

func publicKey(priv []byte) []byte {
	pub, err := curve25519.X25519(priv, curve25519.Basepoint)
	if err != nil {
		panic(err)
	}
	return pub
}

func ipv4(src, dst [4]byte, payload string) []byte {
	p := make([]byte, 20+len(payload))
	p[0] = 0x45
	binary.BigEndian.PutUint16(p[2:], uint16(len(p)))
	p[8] = 64
	p[9] = 17
	copy(p[12:], src[:])
	copy(p[16:], dst[:])
	copy(p[20:], payload)
	return p
}

// remac flips one byte and recomputes MAC1 for the receiver, so the
// tampered message passes the cheap admission check and reaches the
// handshake cryptography.
func remac(msg []byte, at int, receiverPublic []byte) []byte {
	out := append([]byte(nil), msg...)
	out[at] ^= 1
	key := blake2s.Sum256(append([]byte("mac1----"), receiverPublic...))
	mac, _ := blake2s.New128(key[:])
	mac.Write(out[:len(out)-32])
	copy(out[len(out)-32:], mac.Sum(nil))
	for i := len(out) - 16; i < len(out); i++ {
		out[i] = 0
	}
	return out
}

type keys struct {
	goPriv, pionPriv, psk []byte
}

func newKeys() keys { return keys{random(32), random(32), random(32)} }

func (k keys) setup(goHybrid, pionHybrid bool) (*goSide, *pion) {
	g := newGo(goHybrid, k.goPriv, publicKey(k.pionPriv), k.psk)
	p := &pion{start: time.Now()}
	h := "0"
	if pionHybrid {
		h = "1"
	}
	r := p.call("INIT %s %x %x %x 000000", h, k.pionPriv, publicKey(k.goPriv), k.psk)
	if r.status != "OK" {
		panic("pion INIT: " + r.status)
	}
	return g, p
}

func sizes(hybrid bool) (int, int) {
	if hybrid {
		return device.MessageHybridInitiationSize, device.MessageHybridResponseSize
	}
	return device.MessageInitiationSize, device.MessageResponseSize
}

var (
	goAddr   = [4]byte{10, 0, 0, 1}
	pionAddr = [4]byte{10, 0, 0, 2}
)

func taiNow() uint64 { return 0x400000000000000a + uint64(time.Now().Unix()) }

// ---------------------------------------------------------------- scenarios

type vector struct {
	Mode        string  `json:"mode"`
	PionPrivate string  `json:"pion_private"`
	GoPublic    string  `json:"go_public"`
	Psk         string  `json:"psk"`
	Entropy     entropy `json:"pion_entropy"`
	Initiation  string  `json:"initiation"`
	Response    string  `json:"response"`
	GoData      string  `json:"go_data"`
	Plaintext   string  `json:"plaintext"`
	Tai64       uint64  `json:"tai64,omitempty"`
}

// goInitiates: wireguard-go starts the handshake because of queued TUN data.
func goInitiates(hybrid bool) (vector, error) {
	k := newKeys()
	g, p := k.setup(hybrid, hybrid)
	defer g.close()
	initSize, respSize := sizes(hybrid)
	data := ipv4(goAddr, pionAddr, "wireguard-go -> pion")
	g.tun.Outbound <- data
	init := g.nextOfType(1, 5*time.Second)
	if len(init) != initSize {
		return vector{}, fmt.Errorf("wireguard-go initiation is %d bytes, want %d", len(init), initSize)
	}
	e := freshEntropy()
	r := p.call("RECV %d %x %s", p.now(), init, e.args())
	if r.status != "OK" || len(r.tx) != 1 || len(r.tx[0]) != respSize {
		return vector{}, fmt.Errorf("pion response: status=%s tx=%d", r.status, len(r.tx))
	}
	resp := r.tx[0]
	g.bind.toGo <- resp
	goData := g.nextOfType(4, 5*time.Second)
	if goData == nil {
		return vector{}, errors.New("wireguard-go sent no transport data after the pion response")
	}
	r = p.call("RECV %d %x %s", p.now(), goData, freshEntropy().args())
	if r.status != "OK" || len(r.rx) != 1 || !bytes.Equal(r.rx[0], data) {
		return vector{}, fmt.Errorf("pion did not deliver wireguard-go data: status=%s", r.status)
	}
	back := ipv4(pionAddr, goAddr, "pion -> wireguard-go")
	r = p.call("SEND %d %x", p.now(), back)
	if r.status != "OK" || len(r.tx) != 1 {
		return vector{}, fmt.Errorf("pion send: %s", r.status)
	}
	g.bind.toGo <- r.tx[0]
	select {
	case got := <-g.tun.Inbound:
		if !bytes.Equal(got, back) {
			return vector{}, errors.New("wireguard-go delivered different bytes")
		}
	case <-time.After(5 * time.Second):
		return vector{}, errors.New("wireguard-go did not deliver pion data")
	}
	fmt.Printf("  wireguard-go initiation %dB, pion response %dB, data both ways, last_handshake_time_sec=%s\n", len(init), len(resp), g.lastHandshake())
	return vector{Mode: mode(hybrid) + "-go-initiator", PionPrivate: hex.EncodeToString(k.pionPriv), GoPublic: hex.EncodeToString(publicKey(k.goPriv)),
		Psk: hex.EncodeToString(k.psk), Entropy: e, Initiation: hex.EncodeToString(init), Response: hex.EncodeToString(resp),
		GoData: hex.EncodeToString(goData), Plaintext: hex.EncodeToString(data)}, nil
}

// pionInitiates: the Pion peer starts the handshake.
func pionInitiates(hybrid bool) (vector, error) {
	k := newKeys()
	g, p := k.setup(hybrid, hybrid)
	defer g.close()
	initSize, respSize := sizes(hybrid)
	e := freshEntropy()
	tai := taiNow()
	r := p.call("START %d %s %d", p.now(), e.args(), tai)
	if r.status != "OK" || len(r.tx) != 1 || len(r.tx[0]) != initSize {
		return vector{}, fmt.Errorf("pion initiation: status=%s", r.status)
	}
	init := r.tx[0]
	g.bind.toGo <- init
	resp := g.nextOfType(2, 5*time.Second)
	if len(resp) != respSize {
		return vector{}, fmt.Errorf("wireguard-go response is %d bytes, want %d", len(resp), respSize)
	}
	r = p.call("RECV %d %x %s", p.now(), resp, freshEntropy().args())
	if r.status != "OK" || len(r.tx) != 1 || r.tx[0][0] != 4 {
		return vector{}, fmt.Errorf("pion did not confirm: status=%s", r.status)
	}
	g.bind.toGo <- r.tx[0]
	out := ipv4(pionAddr, goAddr, "pion -> wireguard-go")
	r = p.call("SEND %d %x", p.now(), out)
	if r.status != "OK" || len(r.tx) != 1 {
		return vector{}, fmt.Errorf("pion send: %s", r.status)
	}
	g.bind.toGo <- r.tx[0]
	select {
	case got := <-g.tun.Inbound:
		if !bytes.Equal(got, out) {
			return vector{}, errors.New("wireguard-go delivered different bytes")
		}
	case <-time.After(5 * time.Second):
		return vector{}, errors.New("wireguard-go did not deliver pion data")
	}
	data := ipv4(goAddr, pionAddr, "wireguard-go -> pion")
	g.tun.Outbound <- data
	goData := g.nextOfType(4, 5*time.Second)
	r = p.call("RECV %d %x %s", p.now(), goData, freshEntropy().args())
	if r.status != "OK" || len(r.rx) != 1 || !bytes.Equal(r.rx[0], data) {
		return vector{}, fmt.Errorf("pion did not deliver wireguard-go data: %s", r.status)
	}
	fmt.Printf("  pion initiation %dB, wireguard-go response %dB, data both ways, last_handshake_time_sec=%s\n", len(init), len(resp), g.lastHandshake())
	return vector{Mode: mode(hybrid) + "-pion-initiator", PionPrivate: hex.EncodeToString(k.pionPriv), GoPublic: hex.EncodeToString(publicKey(k.goPriv)),
		Psk: hex.EncodeToString(k.psk), Entropy: e, Initiation: hex.EncodeToString(init), Response: hex.EncodeToString(resp),
		GoData: hex.EncodeToString(goData), Plaintext: hex.EncodeToString(data), Tai64: tai}, nil
}

func mode(hybrid bool) string {
	if hybrid {
		return "hybrid"
	}
	return "classic"
}

// tamperGoInitiation: wireguard-go's initiation with one flipped byte (and a
// recomputed MAC1) must be rejected by Pion; the genuine one still works.
func tamperGoInitiation(at int, what string) error {
	k := newKeys()
	g, p := k.setup(true, true)
	defer g.close()
	g.tun.Outbound <- ipv4(goAddr, pionAddr, "x")
	init := g.nextOfType(1, 5*time.Second)
	r := p.call("RECV %d %x %s", p.now(), remac(init, at, publicKey(k.pionPriv)), freshEntropy().args())
	if r.status == "OK" || len(r.tx) != 0 {
		return fmt.Errorf("pion accepted wireguard-go initiation with tampered %s", what)
	}
	r = p.call("RECV %d %x %s", p.now(), init, freshEntropy().args())
	if r.status != "OK" || len(r.tx) != 1 {
		return fmt.Errorf("pion rejected the genuine initiation after tampering: %s", r.status)
	}
	fmt.Printf("  tampered %s rejected (%s); genuine initiation answered\n", what, "ERR")
	return nil
}

// tamperPionResponse: Pion's response with one flipped byte must not
// complete wireguard-go's handshake.
func tamperPionResponse(at int, what string) error {
	k := newKeys()
	g, p := k.setup(true, true)
	defer g.close()
	g.tun.Outbound <- ipv4(goAddr, pionAddr, "x")
	init := g.nextOfType(1, 5*time.Second)
	r := p.call("RECV %d %x %s", p.now(), init, freshEntropy().args())
	g.bind.toGo <- remac(r.tx[0], at, publicKey(k.goPriv))
	if d := g.nextOfType(4, 1500*time.Millisecond); d != nil {
		return fmt.Errorf("wireguard-go sent transport data after a response with tampered %s", what)
	}
	if lh := g.lastHandshake(); lh != "0" {
		return fmt.Errorf("wireguard-go completed a handshake with tampered %s (last_handshake_time_sec=%s)", what, lh)
	}
	fmt.Printf("  tampered %s: wireguard-go sent no data, last_handshake_time_sec=0\n", what)
	return nil
}

// tamperPionInitiation: Pion's initiation with one flipped byte must not be
// answered by wireguard-go.
func tamperPionInitiation(at int, what string) error {
	k := newKeys()
	g, p := k.setup(true, true)
	defer g.close()
	r := p.call("START %d %s %d", p.now(), freshEntropy().args(), taiNow())
	g.bind.toGo <- remac(r.tx[0], at, publicKey(k.goPriv))
	if resp := g.nextOfType(2, 1500*time.Millisecond); resp != nil {
		return fmt.Errorf("wireguard-go answered a pion initiation with tampered %s", what)
	}
	g.bind.toGo <- r.tx[0]
	if resp := g.nextOfType(2, 5*time.Second); resp == nil {
		return errors.New("wireguard-go did not answer the genuine pion initiation")
	}
	fmt.Printf("  tampered %s ignored by wireguard-go; genuine initiation answered\n", what)
	return nil
}

// tamperGoResponse: wireguard-go's response with one flipped byte must be
// rejected by Pion; the genuine one still completes.
func tamperGoResponse(at int, what string) error {
	k := newKeys()
	g, p := k.setup(true, true)
	defer g.close()
	r := p.call("START %d %s %d", p.now(), freshEntropy().args(), taiNow())
	g.bind.toGo <- r.tx[0]
	resp := g.nextOfType(2, 5*time.Second)
	r = p.call("RECV %d %x %s", p.now(), remac(resp, at, publicKey(k.pionPriv)), freshEntropy().args())
	if r.status == "OK" {
		return fmt.Errorf("pion accepted a wireguard-go response with tampered %s", what)
	}
	r = p.call("RECV %d %x %s", p.now(), resp, freshEntropy().args())
	if r.status != "OK" || len(r.tx) != 1 {
		return fmt.Errorf("pion rejected the genuine response after tampering: %s", r.status)
	}
	fmt.Printf("  tampered %s rejected by pion (%s); genuine response completes\n", what, "ERR")
	return nil
}

// mismatch: one side hybrid, the other classic: no handshake completes.
func mismatch() error {
	k := newKeys()
	g, p := k.setup(true, false)
	g.tun.Outbound <- ipv4(goAddr, pionAddr, "x")
	init := g.nextOfType(1, 5*time.Second)
	r := p.call("RECV %d %x %s", p.now(), init, freshEntropy().args())
	g.close()
	if r.status == "OK" || len(r.tx) != 0 {
		return errors.New("classic pion peer answered a hybrid wireguard-go initiation")
	}
	classic := r.status
	k = newKeys()
	g, p = k.setup(false, true)
	defer g.close()
	r = p.call("START %d %s %d", p.now(), freshEntropy().args(), taiNow())
	g.bind.toGo <- r.tx[0]
	if resp := g.nextOfType(2, 1500*time.Millisecond); resp != nil {
		return errors.New("classic wireguard-go peer answered a hybrid pion initiation")
	}
	fmt.Printf("  hybrid wireguard-go -> classic pion: %s; hybrid pion -> classic wireguard-go: no response\n", classic)
	return nil
}

func main() {
	vectors := flag.String("vectors", "", "write the recorded handshakes to this JSON file")
	flag.StringVar(&pionBin, "pion", "", "path to the built wireguard_interop Pion program")
	flag.Parse()
	if pionBin == "" {
		fmt.Fprintln(os.Stderr, "usage: -pion <binary>")
		os.Exit(2)
	}
	fmt.Printf("%s, wireguard-go hybrid construction %q\n", runtime.Version(), device.HybridNoiseConstruction)
	var recorded []vector
	failures := 0
	run := func(name string, f func() error) {
		fmt.Println(name)
		if err := f(); err != nil {
			failures++
			fmt.Println("  FAIL:", err)
			return
		}
		fmt.Println("  PASS")
	}
	for _, hybrid := range []bool{true, false} {
		h := hybrid
		run(fmt.Sprintf("%s handshake, wireguard-go initiator", mode(h)), func() error {
			v, err := goInitiates(h)
			recorded = append(recorded, v)
			return err
		})
		run(fmt.Sprintf("%s handshake, pion initiator", mode(h)), func() error {
			v, err := pionInitiates(h)
			recorded = append(recorded, v)
			return err
		})
	}
	// Initiation: type(4) sender(4) ephemeral(32) enc ML-KEM key(1200) ...
	run("tampered wireguard-go initiation: ML-KEM encapsulation key", func() error { return tamperGoInitiation(8+32+600, "ML-KEM encapsulation key") })
	run("tampered wireguard-go initiation: X25519 ephemeral", func() error { return tamperGoInitiation(8, "X25519 ephemeral") })
	run("tampered pion initiation: ML-KEM encapsulation key", func() error { return tamperPionInitiation(8+32+600, "ML-KEM encapsulation key") })
	run("tampered pion initiation: X25519 ephemeral", func() error { return tamperPionInitiation(8, "X25519 ephemeral") })
	// Response: type(4) sender(4) receiver(4) ephemeral(32) enc ML-KEM ciphertext(1104) ...
	run("tampered pion response: ML-KEM ciphertext", func() error { return tamperPionResponse(12+32+500, "ML-KEM ciphertext") })
	run("tampered pion response: X25519 ephemeral", func() error { return tamperPionResponse(12, "X25519 ephemeral") })
	run("tampered wireguard-go response: ML-KEM ciphertext", func() error { return tamperGoResponse(12+32+500, "ML-KEM ciphertext") })
	run("tampered wireguard-go response: X25519 ephemeral", func() error { return tamperGoResponse(12, "X25519 ephemeral") })
	run("hybrid/classic mismatch", mismatch)
	if *vectors != "" {
		b, _ := json.MarshalIndent(recorded, "", "  ")
		if err := os.WriteFile(*vectors, b, 0o644); err != nil {
			panic(err)
		}
	}
	if failures > 0 {
		fmt.Printf("%d scenario(s) failed\n", failures)
		os.Exit(1)
	}
	fmt.Println("all wireguard-go interoperability scenarios passed")
}
