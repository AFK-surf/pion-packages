// Differential corpus and head-to-head benchmark for the upstream Go disco
// codec (tailscale.com/disco) and the NaCl box envelope used by magicsock.
//
// Usage: go run . [codec|envelope|vectors]
//
// codec:    parses a deterministic xorshift corpus of message bodies with
//           disco.Parse, re-marshals every decoded message, scores
//           betterAddr on deterministic address pairs and prints one line per
//           case for the first 4096 cases plus an FNV-1a digest of all cases.
// envelope: seals and opens Disco envelopes (magic || sender || nonce || box)
//           with a precomputed NaCl box key and prints an FNV-1a digest.
// vectors:  prints fixed envelope test vectors used by envelope_test.pion.
package main

import (
	"encoding/binary"
	"encoding/hex"
	"fmt"
	"net/netip"
	"os"
	"strconv"
	"strings"
	"time"

	"golang.org/x/crypto/curve25519"
	"golang.org/x/crypto/nacl/box"
	"tailscale.com/disco"
)

type rng struct{ x uint64 }

func (r *rng) next() uint64 {
	r.x ^= r.x << 13
	r.x ^= r.x >> 7
	r.x ^= r.x << 17
	return r.x
}

func (r *rng) below(n int) int { return int(r.next() % uint64(n)) }

type fnv struct{ h uint64 }

func newFnv() fnv { return fnv{h: 0xcbf29ce484222325} }

func (f *fnv) add(s string) {
	for i := 0; i < len(s); i++ {
		f.h ^= uint64(s[i])
		f.h *= 0x100000001b3
	}
	f.h ^= 10
	f.h *= 0x100000001b3
}

// corpusBody builds the i-th message body: a type byte, a version byte and a
// payload that is biased towards the structures upstream decodes.
func corpusBody(r *rng) []byte {
	var t byte
	switch r.below(8) {
	case 0, 1, 2:
		t = 1
	case 3, 4:
		t = 2
	case 5, 6:
		t = 3
	default:
		t = byte(r.next())
	}
	var v byte
	if r.below(8) == 0 {
		v = byte(r.next())
	}
	n := r.below(80)
	if t == 3 && r.below(2) == 0 {
		n = 18 * r.below(4)
	}
	if r.below(32) == 0 {
		n = r.below(2)
		b := make([]byte, n)
		for i := range b {
			b[i] = byte(r.next())
		}
		return b
	}
	b := make([]byte, 2+n)
	b[0], b[1] = t, v
	for i := 0; i < n; i++ {
		b[2+i] = byte(r.next())
	}
	p := b[2:]
	switch t {
	case 1:
		if n >= 44 && r.below(3) == 0 {
			for i := 12; i < 44; i++ {
				p[i] = 0
			}
		}
	case 2:
		if n >= 30 && r.below(2) == 0 {
			for i := 12; i < 22; i++ {
				p[i] = 0
			}
			p[22], p[23] = 0xff, 0xff
		}
	case 3:
		for off := 0; off+18 <= n; off += 18 {
			if r.below(2) == 0 {
				for i := off; i < off+10; i++ {
					p[i] = 0
				}
				p[off+10], p[off+11] = 0xff, 0xff
			}
		}
	}
	return b
}

func summarize(b []byte) string {
	if len(b) < 2 {
		return "E"
	}
	if b[0] < 1 || b[0] > 3 {
		return fmt.Sprintf("U %d %d", b[0], b[1])
	}
	m, err := disco.Parse(b)
	if err != nil {
		return "E"
	}
	enc := hex.EncodeToString(m.AppendMarshal(nil))
	switch m := m.(type) {
	case *disco.Ping:
		nk := "-"
		if !m.NodeKey.IsZero() {
			raw := m.NodeKey.AppendTo(nil)
			nk = hex.EncodeToString(raw)
		}
		return fmt.Sprintf("P %x %s %d %s", m.TxID[:], nk, m.Padding, enc)
	case *disco.Pong:
		return fmt.Sprintf("O %x %s %s", m.TxID[:], m.Src.String(), enc)
	case *disco.CallMeMaybe:
		parts := make([]string, len(m.MyNumber))
		for i, ap := range m.MyNumber {
			parts[i] = ap.String()
		}
		return fmt.Sprintf("C %d %s %s", len(m.MyNumber), strings.Join(parts, ","), enc)
	}
	return "?"
}

// Verbatim betterAddr from wgengine/magicsock/endpoint.go at the pinned
// commit, minus the Geneve (VNI) and path-MTU branches this package does
// not model.
type addrQuality struct {
	ap      netip.AddrPort
	latency time.Duration
}

func betterAddr(a, b addrQuality) bool {
	if a.ap == b.ap {
		return false
	}
	if !b.ap.IsValid() {
		return true
	}
	if !a.ap.IsValid() {
		return false
	}
	var aPoints, bPoints int
	if a.latency > b.latency && a.latency > 0 {
		bPoints = int(100 - ((b.latency * 100) / a.latency))
	} else if b.latency > 0 {
		aPoints = int(100 - ((a.latency * 100) / b.latency))
	}
	if a.ap.Addr().IsLoopback() {
		aPoints += 50
	} else if a.ap.Addr().IsLinkLocalUnicast() {
		aPoints += 30
	} else if a.ap.Addr().IsPrivate() {
		aPoints += 20
	}
	if b.ap.Addr().IsLoopback() {
		bPoints += 50
	} else if b.ap.Addr().IsLinkLocalUnicast() {
		bPoints += 30
	} else if b.ap.Addr().IsPrivate() {
		bPoints += 20
	}
	if a.ap.Addr().Is6() {
		aPoints += 10
	}
	if b.ap.Addr().Is6() {
		bPoints += 10
	}
	if aPoints <= 1 && bPoints == 0 {
		return false
	}
	return aPoints > bPoints
}

var addrPool = []string{
	"", "1.2.3.4:555", "5.6.7.8:999", "10.0.0.2:123", "172.16.5.4:41641", "172.32.0.1:7",
	"192.168.0.1:555", "127.0.0.1:41641", "169.254.10.20:1", "100.64.0.1:2",
	"[2001::5]:123", "[2001:db8::1]:41641", "[::1]:555", "[fe80::ce8:474a:a27e:113b]:555",
	"[fd89:1a8a:8888:9999:aaaa:bbbb:cccc:dddd]:555", "[fc00::1]:9", "[::ffff:10.1.2.3]:80",
	"[::ffff:1.2.3.4]:555",
}

func quality(r *rng) addrQuality {
	s := addrPool[r.below(len(addrPool))]
	var q addrQuality
	if s != "" {
		q.ap = netip.MustParseAddrPort(s)
	}
	q.latency = time.Duration(r.below(250)) * time.Millisecond
	return q
}

func runCodec(cases int) {
	r := &rng{x: 0x9e3779b97f4a7c15}
	f := newFnv()
	var w strings.Builder
	for i := 0; i < cases; i++ {
		line := summarize(corpusBody(r))
		a, b := quality(r), quality(r)
		ab, ba := betterAddr(a, b), betterAddr(b, a)
		line += " " + strconv.FormatBool(ab)[:1] + strconv.FormatBool(ba)[:1]
		f.add(line)
		if i < 4096 {
			w.WriteString(line)
			w.WriteByte('\n')
		}
	}
	fmt.Print(w.String())
	fmt.Printf("cases=%d fnv=%016x\n", cases, f.h)
}

func fixedKey(seed byte) (priv, pub [32]byte) {
	for i := range priv {
		priv[i] = seed + byte(i)*7
	}
	p, err := curve25519.X25519(priv[:], curve25519.Basepoint)
	if err != nil {
		panic(err)
	}
	copy(pub[:], p)
	return
}

var magic = []byte(disco.Magic)

func seal(shared *[32]byte, self *[32]byte, nonce *[24]byte, msg disco.Message) []byte {
	pkt := make([]byte, 0, 62+16+64)
	pkt = append(pkt, magic...)
	pkt = append(pkt, self[:]...)
	pkt = append(pkt, nonce[:]...)
	return box.SealAfterPrecomputation(pkt, msg.AppendMarshal(nil), nonce, shared)
}

func runEnvelope(rounds int) {
	aPriv, aPub := fixedKey(1)
	bPriv, bPub := fixedKey(101)
	var ab, ba [32]byte
	box.Precompute(&ab, &bPub, &aPriv)
	box.Precompute(&ba, &aPub, &bPriv)
	r := &rng{x: 0x2545f4914f6cdd1d}
	f := newFnv()
	opened := 0
	for i := 0; i < rounds; i++ {
		var nonce [24]byte
		for j := range nonce {
			nonce[j] = byte(r.next())
		}
		var tx [12]byte
		for j := range tx {
			tx[j] = byte(r.next())
		}
		var msg disco.Message
		switch i % 3 {
		case 0:
			msg = &disco.Ping{TxID: tx, Padding: i % 7}
		case 1:
			msg = &disco.Pong{TxID: tx, Src: netip.AddrPortFrom(netip.AddrFrom4([4]byte{100, 64, byte(i), byte(i >> 8)}), uint16(i))}
		default:
			msg = &disco.CallMeMaybe{MyNumber: []netip.AddrPort{netip.MustParseAddrPort("1.2.3.4:41641"), netip.MustParseAddrPort("[2001:db8::7]:41641")}}
		}
		pkt := seal(&ab, &aPub, &nonce, msg)
		if !disco.LooksLikeDiscoWrapper(pkt) {
			panic("wrapper")
		}
		src, _ := disco.Source(pkt)
		if string(src) != string(aPub[:]) {
			panic("source")
		}
		plain, ok := box.OpenAfterPrecomputation(nil, pkt[62:], (*[24]byte)(pkt[38:62]), &ba)
		if !ok {
			panic("open")
		}
		m, err := disco.Parse(plain)
		if err != nil {
			panic(err)
		}
		opened++
		var h uint64 = 0
		for _, c := range pkt[62:78] {
			h = h<<8 | uint64(c)
		}
		f.add(strconv.FormatUint(h, 16) + " " + strconv.Itoa(len(m.AppendMarshal(nil))))
	}
	fmt.Printf("rounds=%d opened=%d fnv=%016x\n", rounds, opened, f.h)
}

func runVectors() {
	aPriv, aPub := fixedKey(1)
	bPriv, bPub := fixedKey(101)
	var ab [32]byte
	box.Precompute(&ab, &bPub, &aPriv)
	var nonce [24]byte
	for i := range nonce {
		nonce[i] = byte(i * 3)
	}
	fmt.Printf("a_priv %x\na_pub %x\nb_priv %x\nb_pub %x\nnonce %x\n", aPriv, aPub, bPriv, bPub, nonce)
	tx := [12]byte{1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12}
	var nk [32]byte
	nk[1], nk[2], nk[30], nk[31] = 1, 2, 30, 31
	msgs := []disco.Message{
		&disco.Ping{TxID: tx, Padding: 3},
		&disco.Pong{TxID: tx, Src: netip.MustParseAddrPort("[fed0::12]:6666")},
		&disco.CallMeMaybe{MyNumber: []netip.AddrPort{netip.MustParseAddrPort("1.2.3.4:567"), netip.MustParseAddrPort("[2001::3456]:789")}},
	}
	for i, m := range msgs {
		fmt.Printf("env%d %x\n", i, seal(&ab, &aPub, &nonce, m))
	}
	_ = binary.BigEndian
}

func main() {
	mode := "codec"
	if len(os.Args) > 1 {
		mode = os.Args[1]
	}
	switch mode {
	case "codec":
		runCodec(200000)
	case "envelope":
		runEnvelope(100000)
	case "vectors":
		runVectors()
	default:
		fmt.Fprintln(os.Stderr, "usage: disco-bench [codec|envelope|vectors]")
		os.Exit(2)
	}
}
