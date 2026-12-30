// The Go process owns both localhost UDP sockets. The Pion child owns QUIC
// state and supplies the only protocol timer. The line protocol carries
// commands and effects, leaving networking outside the package under test.
package main

import (
	"bufio"
	"context"
	"crypto/ed25519"
	"crypto/rand"
	"crypto/sha256"
	"crypto/tls"
	"crypto/x509"
	"crypto/x509/pkix"
	"encoding/hex"
	"errors"
	"flag"
	"fmt"
	"io"
	"math/big"
	random "math/rand"
	"net"
	"os"
	"os/exec"
	"strconv"
	"strings"
	"sync/atomic"
	"time"

	"github.com/quic-go/quic-go"
	"github.com/quic-go/quic-go/logging"
)

const alpn = "pion-quic-test"

type scenario struct {
	name          string
	group         tls.CurveID
	length        int
	loss          int
	retry         bool
	key           bool
	initialPacket uint16
	sendUDP       int
}

type counts struct{ attempted, dropped int }

type streamState struct {
	sourceID, length, written, received int
	fin                                 bool
}

type driver struct {
	in         io.WriteCloser
	out        *bufio.Scanner
	udp        *net.UDPConn
	base       time.Time
	deadline   time.Time
	timer      time.Time
	random     *random.Rand
	loss       int
	sent, read counts
	retries    int
	tls        string
	confirmed  bool
	verify     string
	open       int
	accepted   int
	keyUpdated bool
	closing    bool
	datagram      string
	exported      *string
	exportErr     bool
	streams       map[int]*streamState
	maxTXBytes    int
	configStatus  string
	maxDgramSize  int
	dgramTooLarge bool
}

func must[T any](v T, err error) T {
	if err != nil {
		panic(err)
	}
	return v
}

func check(err error) {
	if err != nil {
		panic(err)
	}
}

func randomBytes(n int) []byte {
	b := make([]byte, n)
	_, err := rand.Read(b)
	check(err)
	return b
}

func newCertificate() (tls.Certificate, [32]byte) {
	pub, key, err := ed25519.GenerateKey(rand.Reader)
	check(err)
	now := time.Now()
	tmpl := &x509.Certificate{
		SerialNumber: big.NewInt(1),
		Subject:      pkix.Name{CommonName: "localhost"},
		DNSNames:     []string{"localhost"},
		NotBefore:    now.Add(-time.Hour),
		NotAfter:     now.Add(time.Hour),
		KeyUsage:     x509.KeyUsageDigitalSignature,
		ExtKeyUsage:  []x509.ExtKeyUsage{x509.ExtKeyUsageServerAuth},
	}
	der := must(x509.CreateCertificate(rand.Reader, tmpl, tmpl, pub, key))
	return tls.Certificate{Certificate: [][]byte{der}, PrivateKey: key}, sha256.Sum256(der)
}

func serve(ctx context.Context, listener *quic.Listener, done chan<- error, states chan<- tls.ConnectionState) {
	conn, err := listener.Accept(ctx)
	if err != nil {
		done <- err
		return
	}
	states <- conn.ConnectionState().TLS
	go func() {
		for {
			stream, err := conn.AcceptStream(ctx)
			if err != nil {
				return
			}
			go func() {
				if _, err := io.Copy(stream, stream); err != nil {
					stream.CancelWrite(1)
					return
				}
				_ = stream.Close()
			}()
		}
	}()
	go func() {
		for {
			stream, err := conn.AcceptUniStream(ctx)
			if err != nil {
				return
			}
			reply, err := conn.OpenUniStreamSync(ctx)
			if err != nil {
				return
			}
			if _, err := io.Copy(reply, stream); err != nil {
				reply.CancelWrite(1)
				return
			}
			_ = reply.Close()
		}
	}()
	go func() {
		for {
			payload, err := conn.ReceiveDatagram(ctx)
			if err != nil {
				return
			}
			if err := conn.SendDatagram(payload); err != nil {
				_ = conn.CloseWithError(1, err.Error())
				return
			}
		}
	}()
	<-conn.Context().Done()
	done <- context.Cause(conn.Context())
}

func (d *driver) drop(c *counts) bool {
	c.attempted++
	if d.loss > 0 && d.random.Intn(100) < d.loss {
		c.dropped++
		return true
	}
	return false
}

func (d *driver) call(command string, args ...any) {
	if time.Now().After(d.deadline) {
		panic("interop deadline exceeded")
	}
	line := fmt.Sprintf("%s %d", command, time.Since(d.base).Milliseconds())
	for _, arg := range args {
		line += fmt.Sprintf(" %v", arg)
	}
	_, err := fmt.Fprintln(d.in, line)
	check(err)
	d.timer = time.Time{}
	d.accepted = -1
	for d.out.Scan() {
		line := d.out.Text()
		if line == "END" {
			return
		}
		d.effect(strings.SplitN(line, " ", 2))
	}
	panic(fmt.Sprintf("Pion driver exited during %q: %v", command, d.out.Err()))
}

func (d *driver) effect(effect []string) {
	switch effect[0] {
	case "TX":
		raw := must(hex.DecodeString(effect[1]))
		if len(raw) > d.maxTXBytes {
			d.maxTXBytes = len(raw)
		}
		if !d.drop(&d.sent) {
			_, err := d.udp.Write(raw)
			check(err)
		}
	case "TIMER":
		t := must(strconv.ParseInt(effect[1], 10, 64))
		d.timer = d.base.Add(time.Duration(t) * time.Millisecond)
	case "TLS":
		d.tls = effect[1]
	case "CONFIRMED":
		d.confirmed = true
	case "VERIFY":
		d.verify = effect[1]
	case "OPEN":
		d.open = must(strconv.Atoi(effect[1]))
	case "ACCEPTED":
		d.accepted = must(strconv.Atoi(effect[1]))
	case "DATAGRAM":
		d.datagram = effect[1]
	case "DATAGRAM_TOO_LARGE":
		d.dgramTooLarge = true
	case "CONFIG_OK", "CONFIG_ERR":
		d.configStatus = effect[0]
	case "MAX_DATAGRAM":
		if effect[1] == "none" {
			d.maxDgramSize = -1
		} else {
			d.maxDgramSize = must(strconv.Atoi(effect[1]))
		}
	case "KEY":
		d.keyUpdated = true
	case "KEY_WAIT":
	case "STREAM":
		parts := strings.SplitN(effect[1], " ", 3)
		d.receiveStream(must(strconv.Atoi(parts[0])), must(hex.DecodeString(parts[2])), parts[1] == "1")
	case "EXPORT":
		d.exported = &effect[1]
	case "EXPORT_ERR":
		d.exportErr = true
	case "CLOSED":
		if !d.closing || effect[1] != "42 0" {
			panic("unexpected QUIC close " + effect[1])
		}
	default:
		panic("unexpected Pion effect: " + strings.Join(effect, " "))
	}
}

func (d *driver) expectExportError() {
	d.exported, d.exportErr = nil, false
	d.call("EXPORT", hex.EncodeToString([]byte("EXPORTER-quic-interop")), "none", 0)
	if d.exported != nil || !d.exportErr {
		panic("expected the exporter to reject an inactive connection")
	}
}

func (d *driver) compareExporter(state tls.ConnectionState) {
	const label = "EXPORTER-quic-interop"
	contexts := []struct {
		token string
		bytes []byte
	}{{"none", nil}, {"empty", []byte{}}, {"0001ff", []byte{0, 1, 255}}}
	for _, ctx := range contexts {
		for _, length := range []int{0, 32, 64} {
			want := must(state.ExportKeyingMaterial(label, ctx.bytes, length))
			d.exported, d.exportErr = nil, false
			d.call("EXPORT", hex.EncodeToString([]byte(label)), ctx.token, length)
			if d.exportErr || d.exported == nil || *d.exported != hex.EncodeToString(want) {
				panic(fmt.Sprintf("QUIC exporter mismatch for context %s, length %d", ctx.token, length))
			}
		}
	}
}

func (d *driver) receiveStream(id int, data []byte, fin bool) {
	s, ok := d.streams[id]
	if !ok || s.fin {
		panic(fmt.Sprintf("unexpected data on stream %d", id))
	}
	for i, b := range data {
		offset := s.received + i
		if expected := byte(offset*31 + offset/257 + s.sourceID*17); expected != b {
			panic(fmt.Sprintf("stream %d offset %d: got %x, expected %x", id, offset, b, expected))
		}
	}
	s.received += len(data)
	if s.received > s.length || (fin && s.received != s.length) {
		panic(fmt.Sprintf("stream %d final size: received %d, expected %d", id, s.received, s.length))
	}
	s.fin = fin
}

func (d *driver) step() {
	deadline := d.deadline
	if !d.timer.IsZero() && d.timer.Before(deadline) {
		deadline = d.timer
	}
	check(d.udp.SetReadDeadline(deadline))
	var packet [65536]byte
	for {
		n, err := d.udp.Read(packet[:])
		if err != nil {
			var timeout net.Error
			if errors.As(err, &timeout) && timeout.Timeout() {
				d.call("TICK")
				return
			}
			panic(err)
		}
		if d.drop(&d.read) {
			continue
		}
		if n >= 7 && packet[0]&0xf0 == 0xf0 {
			d.retries++
		}
		d.call("RX", hex.EncodeToString(packet[:n]))
		return
	}
}

func (d *driver) transfer(count, length int) {
	ids := make([]int, count)
	for i := range ids {
		d.call("OPEN", "bidi")
		ids[i] = d.open
		d.streams[d.open] = &streamState{sourceID: d.open, length: length}
	}
	for {
		done := true
		progress := false
		for _, id := range ids {
			s := d.streams[id]
			if !s.fin {
				done = false
			}
			if s.written < s.length {
				n := min(32*1024, s.length-s.written)
				fin := 0
				if s.written+n == s.length {
					fin = 1
				}
				d.call("WRITE", id, s.written, n, fin)
				if d.accepted < 0 || d.accepted > n {
					panic("invalid write result")
				}
				s.written += d.accepted
				progress = progress || d.accepted > 0
			}
		}
		if done {
			return
		}
		if !progress {
			d.step()
		}
	}
}

func (d *driver) transferUni() {
	d.call("OPEN", "uni")
	id := d.open
	if id != 2 {
		panic("unexpected first client uni ID")
	}
	s := &streamState{sourceID: id, length: 8192}
	d.streams[3] = s
	for s.written < s.length {
		d.call("WRITE", id, s.written, s.length-s.written, 1)
		if d.accepted <= 0 {
			d.step()
		} else {
			s.written += d.accepted
		}
	}
	for !s.fin {
		d.step()
	}
}

func (d *driver) queryMaxDatagramSize() int {
	d.maxDgramSize = -2
	d.call("MAX_DATAGRAM_SIZE")
	if d.maxDgramSize < 0 {
		panic("unexpected missing max_datagram_size")
	}
	return d.maxDgramSize
}

func (d *driver) expectDatagramTooLarge(size int) {
	d.dgramTooLarge = false
	d.call("DATAGRAM", hex.EncodeToString(make([]byte, size)))
	if !d.dgramTooLarge {
		panic(fmt.Sprintf("expected DatagramTooLarge for %d bytes", size))
	}
}

func (d *driver) echoSizedDatagram(size, maxWire int) int {
	raw := make([]byte, size)
	for i := range raw {
		raw[i] = byte(i*31 + i/251 + 5)
	}
	want := hex.EncodeToString(raw)
	d.datagram = ""
	d.dgramTooLarge = false
	d.maxTXBytes = 0
	d.call("DATAGRAM", want)
	if d.dgramTooLarge {
		panic(fmt.Sprintf("unexpected DatagramTooLarge for %d bytes", size))
	}
	for d.datagram == "" {
		d.step()
	}
	if d.datagram != want {
		panic(fmt.Sprintf("sized DATAGRAM echo mismatch for %d bytes", size))
	}
	txBytes := d.maxTXBytes
	if txBytes <= 0 || txBytes > maxWire {
		panic(fmt.Sprintf("wire UDP length %d out of (0, %d] for %d-byte payload", txBytes, maxWire, size))
	}
	return txBytes
}

func (d *driver) verifyDatagramMTU(s scenario) {
	// Post-start mutation must be rejected as InvalidState.
	d.configStatus = ""
	d.call("SET_MAX_SEND_UDP", 1400)
	if d.configStatus != "CONFIG_ERR" {
		panic(fmt.Sprintf("%s expected CONFIG_ERR after start, got %q", s.name, d.configStatus))
	}

	budget := d.queryMaxDatagramSize()
	d.expectDatagramTooLarge(budget + 1)
	if s.sendUDP == 0 {
		// Default 1200 mode: 1158B fits (20B CID reserve), 1296B (1280+16) is rejected.
		if budget != 1158 {
			panic(fmt.Sprintf("%s expected default max_datagram_size=1158, got %d", s.name, budget))
		}
		d.expectDatagramTooLarge(1296)
		wire := d.echoSizedDatagram(budget, 1200)
		fmt.Printf("%s DATAGRAM MTU verified against quic-go: default=%d (1296 rejected, max wire=%dB)\n",
			s.name, budget, wire)
		return
	}

	expectedOuter := min(s.sendUDP, 1452)
	expectedBudget := expectedOuter - 42
	if budget != expectedBudget || budget < 1296 {
		panic(fmt.Sprintf("%s expected max_datagram_size=%d (outer=%d), got %d", s.name, expectedBudget, expectedOuter, budget))
	}
	wire1296 := d.echoSizedDatagram(1296, expectedOuter)
	wireMax := d.echoSizedDatagram(budget, expectedOuter)
	fmt.Printf("%s DATAGRAM MTU verified against quic-go: configured=%d effective=%d budget=%d (1296 wire=%dB, max wire=%dB)\n",
		s.name, s.sendUDP, expectedOuter, budget, wire1296, wireMax)
}

func run(pion string, s scenario) {
	ctx, cancel := context.WithTimeout(context.Background(), 45*time.Second)
	defer cancel()
	cert, pin := newCertificate()
	udp := must(net.ListenUDP("udp4", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)}))
	defer udp.Close()
	transport := &quic.Transport{
		Conn:                udp,
		VerifySourceAddress: func(net.Addr) bool { return s.retry },
	}
	defer transport.Close()
	var updated atomic.Uint32
	listener := must(transport.Listen(&tls.Config{
		MinVersion: tls.VersionTLS13, Certificates: []tls.Certificate{cert},
		NextProtos: []string{alpn}, CurvePreferences: []tls.CurveID{s.group},
		SessionTicketsDisabled: true,
	}, &quic.Config{
		Versions:                       []quic.Version{quic.Version1},
		EnableDatagrams:                true,
		DisablePathMTUDiscovery:        true,
		InitialPacketSize:              s.initialPacket,
		InitialStreamReceiveWindow:     32 * 1024,
		MaxStreamReceiveWindow:         32 * 1024,
		InitialConnectionReceiveWindow: 64 * 1024,
		MaxConnectionReceiveWindow:     64 * 1024,
		Tracer: func(context.Context, logging.Perspective, quic.ConnectionID) *logging.ConnectionTracer {
			return &logging.ConnectionTracer{
				UpdatedKey: func(_ logging.KeyPhase, remote bool) {
					if remote {
						updated.Add(1)
					}
				},
			}
		},
	}))
	defer listener.Close()
	serverDone := make(chan error, 1)
	states := make(chan tls.ConnectionState, 1)
	go serve(ctx, listener, serverDone, states)
	client := must(net.DialUDP("udp4", nil, udp.LocalAddr().(*net.UDPAddr)))
	defer client.Close()
	check(client.SetReadBuffer(1024 * 1024))

	cmd := exec.CommandContext(ctx, "stdbuf", "-oL", pion)
	in := must(cmd.StdinPipe())
	out := must(cmd.StdoutPipe())
	cmd.Stderr = os.Stderr
	check(cmd.Start())
	defer func() {
		_ = in.Close()
		_ = cmd.Wait()
	}()
	deadline, _ := ctx.Deadline()
	d := &driver{
		in: in, out: bufio.NewScanner(out), udp: client,
		base: time.Now(), deadline: deadline, random: random.New(random.NewSource(7441)),
		loss: s.loss, streams: make(map[int]*streamState),
	}
	group := "classic"
	if s.group == tls.X25519MLKEM768 {
		group = "hybrid"
	}
	hostVerify := s.name == "hybrid"
	pinArg := hex.EncodeToString(pin[:])
	if hostVerify {
		pinArg = "-"
	}
	startArgs := []any{
		group, pinArg,
		hex.EncodeToString(randomBytes(32)), hex.EncodeToString(randomBytes(32)),
		hex.EncodeToString(randomBytes(64)), hex.EncodeToString(randomBytes(8)),
		hex.EncodeToString(randomBytes(8)),
	}
	startArgs = append(startArgs, s.sendUDP, time.Now().Unix())
	d.call("START", startArgs...)
	d.expectExportError()
	if s.initialPacket > 0 && d.maxTXBytes != 1200 {
		panic(fmt.Sprintf("expected Initial packet size 1200, got %d", d.maxTXBytes))
	}
	verified := false
	for !d.confirmed {
		d.step()
		if d.verify != "" {
			if !hostVerify || verified {
				panic("unexpected TLS host verification")
			}
			request := strings.SplitN(d.verify, " ", 2)
			leaf := must(x509.ParseCertificate(must(hex.DecodeString(request[1]))))
			roots := x509.NewCertPool()
			roots.AddCert(must(x509.ParseCertificate(cert.Certificate[0])))
			_ = must(leaf.Verify(x509.VerifyOptions{DNSName: request[0], Roots: roots}))
			d.verify = ""
			d.call("VERIFY")
			verified = true
			fmt.Printf("%s TLS certificate verified through the host effect\n", s.name)
		}
	}
	if verified != hostVerify {
		panic("missing TLS host verification")
	}
	if d.tls != fmt.Sprintf("%d %s", s.group, alpn) || s.retry != (d.retries > 0) {
		panic(fmt.Sprintf("handshake mismatch: TLS=%q Retry=%d", d.tls, d.retries))
	}
	fmt.Printf("%s TLS 1.3 group=%s (0x%04x) ALPN=%s Retry=%d\n", s.name, group, uint16(s.group), alpn, d.retries)
	select {
	case state := <-states:
		d.compareExporter(state)
		fmt.Printf("%s TLS exporter matched quic-go (9 context/length pairs)\n", s.name)
	case err := <-serverDone:
		panic(fmt.Sprintf("server exited before exporting: %v", err))
	case <-ctx.Done():
		panic("server handshake did not complete")
	}
	d.transfer(3, s.length)
	fmt.Printf("%s 3 concurrent bidi streams byte-exact: %d bytes in each direction\n", s.name, 3*s.length)
	if s.loss > 0 {
		if d.sent.dropped == 0 || d.read.dropped == 0 {
			panic("loss run did not exercise both directions")
		}
		fmt.Printf("%s seeded UDP loss p=%d%%: client->server %d/%d dropped, server->client %d/%d dropped\n",
			s.name, s.loss, d.sent.dropped, d.sent.attempted, d.read.dropped, d.read.attempted)
		d.loss = 0
	}
	payload := "646174616772616d"
	d.call("DATAGRAM", payload)
	for d.datagram == "" {
		d.step()
	}
	if d.datagram != payload {
		panic("DATAGRAM echo mismatch")
	}
	fmt.Printf("%s DATAGRAM byte-exact echo\n", s.name)
	if s.initialPacket > 0 {
		d.verifyDatagramMTU(s)
	}
	if s.key {
		d.transferUni()
		fmt.Printf("%s uni streams byte-exact: 8192 bytes in each direction\n", s.name)
		d.call("PING")
		for !d.keyUpdated {
			d.call("KEY")
			if !d.keyUpdated {
				d.step()
			}
		}
		d.transfer(1, 65536)
		if updated.Load() == 0 {
			panic("quic-go did not observe the peer key update")
		}
		fmt.Printf("%s 1-RTT Key Update observed by quic-go, 65536 more bytes in each direction\n", s.name)
	}
	d.closing = true
	d.call("CLOSE")
	d.expectExportError()
	select {
	case err := <-serverDone:
		var close *quic.ApplicationError
		if !errors.As(err, &close) || !close.Remote || close.ErrorCode != 42 || close.ErrorMessage != "done" {
			panic(fmt.Sprintf("graceful peer CONNECTION_CLOSE: %v", err))
		}
	case <-ctx.Done():
		panic("server did not see CONNECTION_CLOSE")
	}
	fmt.Printf("%s graceful CONNECTION_CLOSE code=42\n", s.name)
}

func main() {
	pion := flag.String("pion", "", "path to the Pion interop driver")
	only := flag.String("scenario", "", "comma-separated scenario names (datagram_mtu selects the group, empty runs all)")
	flag.Parse()
	if *pion == "" {
		flag.Usage()
		os.Exit(2)
	}
	scenarios := []scenario{
		{name: "classic", group: tls.X25519, length: 1024 * 1024, key: true},
		{name: "hybrid", group: tls.X25519MLKEM768, length: 16384},
		{name: "loss", group: tls.X25519, length: 1024 * 1024, loss: 10},
		{name: "retry", group: tls.X25519MLKEM768, length: 16384, retry: true},
		{name: "datagram_mtu_default", group: tls.X25519, length: 16384, initialPacket: 1452},
		{name: "datagram_mtu_clamped", group: tls.X25519, length: 16384, initialPacket: 1452, sendUDP: 1500},
		{name: "datagram_mtu_1360", group: tls.X25519, length: 16384, initialPacket: 1452, sendUDP: 1360},
	}
	selected := make(map[string]bool)
	if *only != "" {
		for _, name := range strings.Split(*only, ",") {
			found := false
			for _, s := range scenarios {
				if name == s.name || (name == "datagram_mtu" && strings.HasPrefix(s.name, name)) {
					selected[s.name] = true
					found = true
				}
			}
			if !found {
				fmt.Fprintln(os.Stderr, "unknown scenario:", name)
				os.Exit(2)
			}
		}
	}
	for _, s := range scenarios {
		if *only == "" || selected[s.name] {
			run(*pion, s)
		}
	}
}
