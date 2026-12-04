// Interoperability check between packages/tls13 and a real Go crypto/tls
// TLS 1.3 server: X25519MLKEM768 (0x11EC) by default, HelloRetryRequest
// fallback to X25519 (0x001D) when the server only enables X25519, and the
// classic-only client configuration. Each case exchanges application data
// both ways after the handshake.
//
// The Pion side is a line-driven program (../pion). It is Sans-IO and
// deterministic given its inputs, so every step replays the whole command
// history; all entropy comes from crypto/rand here.
//
//	go run . -pion /path/to/tls13_interop
package main

import (
	"bufio"
	"bytes"
	"crypto/rand"
	"crypto/sha256"
	"crypto/tls"
	"encoding/binary"
	"encoding/hex"
	"errors"
	"flag"
	"fmt"
	"net"
	"os"
	"os/exec"
	"runtime"
	"strings"
	"time"
)

// Test-only Ed25519 leaf for example.com (packages/tls13/fixtures_test.pion).
const certPEM = `-----BEGIN CERTIFICATE-----
MIIBPzCB8qADAgECAgECMAUGAytlcDAfMR0wGwYDVQQDDBRQaW9uIFRlc3QgRWQy
NTUxOSBDQTAeFw0yNjAxMDEwMDAwMDBaFw0zNjAxMDEwMDAwMDBaMBYxFDASBgNV
BAMMC2V4YW1wbGUuY29tMCowBQYDK2VwAyEAu8k1RalkV2L6uxwkFh0LO527QgnM
3lq4MZ2h9JHL3aSjXDBaMAwGA1UdEwEB/wQCMAAwDgYDVR0PAQH/BAQDAgeAMBMG
A1UdJQQMMAoGCCsGAQUFBwMBMCUGA1UdEQQeMByCC2V4YW1wbGUuY29tgg0qLmV4
YW1wbGUuY29tMAUGAytlcANBAI/cWTFZgAok9DHCkLJYTWiDLj9XlDR3PGFda6Rs
CQhmxL2pgfgMLPeQgJi/Mf7Wfd+s1bIc702cqhXltqAuBg8=
-----END CERTIFICATE-----
`

const keyPEM = `-----BEGIN PRIVATE KEY-----
MC4CAQAwBQYDK2VwBCIEIDjb+gyNX0qvf3g5Lxn8KjPfvg1u9EnTMj43Xv1dZQvD
-----END PRIVATE KEY-----
`

var pionBin string

type pion struct{ history []string }

type result struct {
	tx, app   [][]byte
	connected string
	status    string
}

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
		cur = append(cur, sc.Text())
		if strings.HasPrefix(sc.Text(), "END ") {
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
		case strings.HasPrefix(line, "APP "):
			r.app = append(r.app, mustHex(line[4:]))
		case strings.HasPrefix(line, "CONNECTED "):
			r.connected = line[10:]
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

var hrrRandom = mustHex("cf21ad74e59a6111be1d8c021e65b891c2a211167abb8c5e079e09e2c8a8339c")

// serverHellos lists (group, isHelloRetryRequest) for every plaintext
// ServerHello record the Go server sent, read straight off the wire.
func serverHellos(stream []byte) [][2]int {
	var out [][2]int
	for p := 0; p+5 <= len(stream); {
		n := int(binary.BigEndian.Uint16(stream[p+3:]))
		rec := stream[p+5 : min(p+5+n, len(stream))]
		if stream[p] == 22 && len(rec) > 4 && rec[0] == 2 {
			body := rec[4:]
			retry := 0
			if bytes.Equal(body[2:34], hrrRandom) {
				retry = 1
			}
			q := 34
			q += 1 + int(body[q])
			q += 3
			end := q + 2 + int(binary.BigEndian.Uint16(body[q:]))
			q += 2
			group := -1
			for q+4 <= end {
				t := binary.BigEndian.Uint16(body[q:])
				l := int(binary.BigEndian.Uint16(body[q+2:]))
				if t == 51 {
					group = int(binary.BigEndian.Uint16(body[q+4:]))
				}
				q += 4 + l
			}
			out = append(out, [2]int{group, retry})
		}
		p += 5 + n
	}
	return out
}

// relay reads what the server sends until it has been quiet for a moment.
func collect(chunks chan []byte, wait time.Duration) []byte {
	var buf []byte
	timer := time.NewTimer(wait)
	defer timer.Stop()
	for {
		select {
		case c, ok := <-chunks:
			if !ok {
				return buf
			}
			buf = append(buf, c...)
			timer.Reset(200 * time.Millisecond)
		case <-timer.C:
			return buf
		}
	}
}

func handshake(name string, curves []tls.CurveID, pionMode string, wantGroup int, wantRetry bool) error {
	pair, err := tls.X509KeyPair([]byte(certPEM), []byte(keyPEM))
	if err != nil {
		return err
	}
	pin := sha256.Sum256(pair.Certificate[0])
	srv := &tls.Config{Certificates: []tls.Certificate{pair}, MinVersion: tls.VersionTLS13, CurvePreferences: curves}
	client, server := net.Pipe()
	defer client.Close()
	served := make(chan error, 1)
	go func() {
		s := tls.Server(server, srv)
		if err := s.Handshake(); err != nil {
			served <- err
			return
		}
		buf := make([]byte, 256)
		n, err := s.Read(buf)
		if err != nil {
			served <- err
			return
		}
		_, err = s.Write(append([]byte("pong from go crypto/tls: "), buf[:n]...))
		served <- err
	}()
	chunks := make(chan []byte, 64)
	go func() {
		defer close(chunks)
		for {
			b := make([]byte, 1<<16)
			n, err := client.Read(b)
			if n > 0 {
				chunks <- b[:n]
			}
			if err != nil {
				return
			}
		}
	}()
	send := func(rs [][]byte) {
		for _, b := range rs {
			if _, err := client.Write(b); err != nil {
				panic(err)
			}
		}
	}
	p := &pion{}
	if r := p.call("INIT %s %x %x %x %x", pionMode, random(32), random(32), random(64), pin); r.status != "OK" {
		return errors.New("pion INIT: " + r.status)
	}
	r := p.call("START")
	var wire []byte
	connected := ""
	for i := 0; i < 4 && connected == ""; i++ {
		send(r.tx)
		in := collect(chunks, 5*time.Second)
		if len(in) == 0 {
			return fmt.Errorf("go server sent nothing (round %d)", i)
		}
		wire = append(wire, in...)
		r = p.call("RECV %x", in)
		if r.status != "OK" {
			return fmt.Errorf("pion: %s", r.status)
		}
		connected = r.connected
	}
	if connected == "" {
		return errors.New("pion did not connect")
	}
	send(r.tx)
	msg := []byte("ping from pion tls13")
	r = p.call("WRITE %x", msg)
	send(r.tx)
	if err := <-served; err != nil {
		return fmt.Errorf("go server: %v", err)
	}
	in := collect(chunks, 5*time.Second)
	r = p.call("RECV %x", in)
	want := append([]byte("pong from go crypto/tls: "), msg...)
	var got []byte
	for _, a := range r.app {
		got = append(got, a...)
	}
	if r.status != "OK" || !bytes.Equal(got, want) {
		return fmt.Errorf("pion application data %q (status %s)", got, r.status)
	}
	hellos := serverHellos(wire)
	if wantRetry && (len(hellos) != 2 || hellos[0][1] != 1 || hellos[0][0] != wantGroup) {
		return fmt.Errorf("expected a HelloRetryRequest for 0x%04x on the wire, saw %v", wantGroup, hellos)
	}
	last := hellos[len(hellos)-1]
	if last[1] != 0 || last[0] != wantGroup {
		return fmt.Errorf("go server selected %v, want 0x%04x", last, wantGroup)
	}
	retry := "0"
	if wantRetry {
		retry = "1"
	}
	if connected != fmt.Sprintf("%d %s", wantGroup, retry) {
		return fmt.Errorf("pion reports %q", connected)
	}
	fmt.Printf("  wire ServerHello records (group, hrr): %s; pion CONNECTED group=0x%04x hello_retry=%s; app data both ways (%q)\n",
		describe(hellos), wantGroup, retry, got)
	return nil
}

func describe(h [][2]int) string {
	var parts []string
	for _, x := range h {
		kind := "ServerHello"
		if x[1] == 1 {
			kind = "HelloRetryRequest"
		}
		parts = append(parts, fmt.Sprintf("%s 0x%04x", kind, x[0]))
	}
	return strings.Join(parts, ", ")
}

func main() {
	flag.StringVar(&pionBin, "pion", "", "path to the built tls13_interop Pion program")
	flag.Parse()
	if pionBin == "" {
		fmt.Fprintln(os.Stderr, "usage: -pion <binary>")
		os.Exit(2)
	}
	fmt.Println(runtime.Version())
	cases := []struct {
		name   string
		curves []tls.CurveID
		mode   string
		group  int
		retry  bool
	}{
		{"go default server (X25519MLKEM768 enabled), pion default client", nil, "hybrid", 0x11EC, false},
		{"go server with explicit [X25519MLKEM768, X25519], pion default client", []tls.CurveID{tls.X25519MLKEM768, tls.X25519}, "hybrid", 0x11EC, false},
		{"go server with only X25519, pion default client (HelloRetryRequest)", []tls.CurveID{tls.X25519}, "hybrid", 0x001D, true},
		{"go default server, pion classic-only client", nil, "classic", 0x001D, false},
	}
	failures := 0
	for _, c := range cases {
		fmt.Println(c.name)
		if err := handshake(c.name, c.curves, c.mode, c.group, c.retry); err != nil {
			failures++
			fmt.Println("  FAIL:", err)
			continue
		}
		fmt.Println("  PASS")
	}
	if failures > 0 {
		fmt.Printf("%d case(s) failed\n", failures)
		os.Exit(1)
	}
	fmt.Println("all crypto/tls interoperability cases passed")
}
