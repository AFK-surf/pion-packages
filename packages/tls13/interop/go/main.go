// Interoperability check between packages/tls13 and a real Go crypto/tls
// TLS 1.3 server: X25519MLKEM768 (0x11EC) by default, HelloRetryRequest
// fallback to X25519 (0x001D) when the server only enables X25519, and the
// classic-only client configuration, plus NIST P-384 certificate chains
// verified in pure Pion against a single CA anchor ("P-384 root -> P-384
// intermediate -> P-384 / P-256 leaf" and "RSA root -> P-384 intermediate ->
// P-384 leaf", with ecdsa_secp384r1_sha384 / ecdsa_secp256r1_sha256
// CertificateVerify) and their rejections. Each successful case exchanges
// application data both ways after the handshake.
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
	"crypto"
	"crypto/ecdsa"
	"crypto/elliptic"
	"crypto/rand"
	"crypto/rsa"
	"crypto/sha256"
	"crypto/tls"
	"crypto/x509"
	"crypto/x509/pkix"
	"encoding/binary"
	"encoding/hex"
	"errors"
	"flag"
	"fmt"
	"math/big"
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
	exported  string
	hasExport bool
	ech       bool
	alert     []byte
	// Retry configurations of an ECH rejection: hex, "-" for none, "" without a rejection.
	retry string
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
		case strings.HasPrefix(line, "EXPORT "):
			r.exported, r.hasExport = line[7:], true
		case line == "ECH accepted":
			r.ech = true
		case strings.HasPrefix(line, "ALERT "):
			r.alert = mustHex(line[6:])
		case strings.HasPrefix(line, "RETRY "):
			r.retry = line[6:]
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

type hcase struct {
	name   string
	curves []tls.CurveID
	mode   string
	group  int
	retry  bool
	// Server certificate chain (nil: the Ed25519 leaf above, pinned by SHA-256).
	cert *tls.Certificate
	// CA anchor DER for pure-Pion chain verification (with cert).
	anchor []byte
	// Expected CertificateVerify signature scheme (0: Ed25519 0x0807).
	scheme int
	// Non-empty: the Pion client must fail with an error containing this text.
	fail string
	// Nonzero: offer only this cipher suite and check the exporter against Go.
	suite uint16
}

func handshake(c hcase) error {
	curves, pionMode, wantGroup, wantRetry := c.curves, c.mode, c.group, c.retry
	pair, err := tls.X509KeyPair([]byte(certPEM), []byte(keyPEM))
	if err != nil {
		return err
	}
	if c.cert != nil {
		pair = *c.cert
	}
	wantScheme := c.scheme
	if wantScheme == 0 {
		wantScheme = 0x0807
	}
	pin := sha256.Sum256(pair.Certificate[0])
	srv := &tls.Config{Certificates: []tls.Certificate{pair}, MinVersion: tls.VersionTLS13, CurvePreferences: curves}
	client, server := net.Pipe()
	defer client.Close()
	served := make(chan error, 1)
	states := make(chan tls.ConnectionState, 1)
	go func() {
		s := tls.Server(server, srv)
		if err := s.Handshake(); err != nil {
			served <- err
			return
		}
		states <- s.ConnectionState()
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
	initArgs := fmt.Sprintf("%x - %d", pin, time.Now().Unix())
	if c.anchor != nil {
		initArgs = fmt.Sprintf("- %x %d", c.anchor, time.Now().Unix())
	}
	if c.suite != 0 {
		initArgs += fmt.Sprintf(" %d", c.suite)
	}
	if r := p.call("INIT %s %x %x %x %s", pionMode, random(32), random(32), random(64), initArgs); r.status != "OK" {
		return errors.New("pion INIT: " + r.status)
	}
	if c.suite != 0 {
		if r := p.call("EXPORT %x none 0", "EXPORTER-interop"); r.status == "OK" {
			return errors.New("export succeeded before TLS handshake")
		}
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
			if c.fail != "" && strings.Contains(r.status, c.fail) {
				fmt.Printf("  pion rejected as expected: %s\n", r.status)
				return nil
			}
			return fmt.Errorf("pion: %s", r.status)
		}
		connected = r.connected
	}
	if c.fail != "" {
		return fmt.Errorf("pion connected (%q) but should have failed with %q", connected, c.fail)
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
	if c.suite != 0 {
		state := <-states
		if state.CipherSuite != c.suite {
			return fmt.Errorf("negotiated cipher suite 0x%04x, want 0x%04x", state.CipherSuite, c.suite)
		}
		if err := compareExporter(p, state); err != nil {
			return err
		}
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
	if connected != fmt.Sprintf("%d %s %d", wantGroup, retry, wantScheme) {
		return fmt.Errorf("pion reports %q", connected)
	}
	fmt.Printf("  wire ServerHello records (group, hrr): %s; pion CONNECTED group=0x%04x hello_retry=%s signature_scheme=0x%04x; app data both ways (%q)\n",
		describe(hellos), wantGroup, retry, wantScheme, got)
	return nil
}

func compareExporter(p *pion, state tls.ConnectionState) error {
	// A binary label also verifies that the Pion API preserves bytes verbatim.
	const label = "EXPORTER-interop\x00\xfe"
	contexts := []struct {
		token string
		bytes []byte
	}{{"none", nil}, {"empty", []byte{}}, {"0001ff", []byte{0, 1, 255}}}
	limit := 255 * 32
	if state.CipherSuite == tls.TLS_AES_256_GCM_SHA384 {
		limit = 255 * 48
	}
	for _, context := range contexts {
		for _, length := range []int{0, 32, 64, limit} {
			want, err := state.ExportKeyingMaterial(label, context.bytes, length)
			if err != nil {
				return err
			}
			r := p.call("EXPORT %x %s %d", label, context.token, length)
			if r.status != "OK" || !r.hasExport || r.exported != hex.EncodeToString(want) {
				return fmt.Errorf("exporter mismatch for suite 0x%04x, context %s, length %d", state.CipherSuite, context.token, length)
			}
		}
	}
	if r := p.call("EXPORT %x none %d", label, limit+1); r.status == "OK" {
		return errors.New("export succeeded past the HKDF length limit")
	}
	p.call("CLOSE")
	if r := p.call("EXPORT %x none 0", label); r.status == "OK" {
		return errors.New("export succeeded after TLS close")
	}
	fmt.Printf("  exporter matched Go for suite 0x%04x (12 context/length pairs)\n", state.CipherSuite)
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
	ech := flag.Bool("ech", false, "run the Encrypted ClientHello cases instead")
	flag.Parse()
	if pionBin == "" {
		fmt.Fprintln(os.Stderr, "usage: -pion <binary>")
		os.Exit(2)
	}
	fmt.Println(runtime.Version())
	if *ech {
		os.Exit(echCases())
	}
	pki := newPKI()
	cases := []hcase{
		{name: "go default server (X25519MLKEM768 enabled), pion default client", mode: "hybrid", group: 0x11EC},
		{name: "go server with explicit [X25519MLKEM768, X25519], pion default client", curves: []tls.CurveID{tls.X25519MLKEM768, tls.X25519}, mode: "hybrid", group: 0x11EC},
		{name: "go server with only X25519, pion default client (0 HRR)", curves: []tls.CurveID{tls.X25519}, mode: "hybrid", group: 0x001D, retry: false, suite: tls.TLS_AES_128_GCM_SHA256},
		{name: "go server with only X25519, pion single-share hybrid client (HelloRetryRequest)", curves: []tls.CurveID{tls.X25519}, mode: "hybrid-hrr", group: 0x001D, retry: true, suite: tls.TLS_AES_128_GCM_SHA256},
		{name: "go default server, pion classic-only client", mode: "classic", group: 0x001D},
		{name: "P-384 root -> P-384 intermediate -> P-384 leaf, ecdsa_secp384r1_sha384, pion SingleCaDer", mode: "hybrid", group: 0x11EC,
			cert: pki.chain(pki.leaf384, pki.int384), anchor: pki.root384, scheme: 0x0503},
		{name: "P-384 root -> P-384 intermediate -> P-256 leaf, ecdsa_secp256r1_sha256, pion SingleCaDer", mode: "hybrid", group: 0x11EC,
			cert: pki.chain(pki.leaf256, pki.int384), anchor: pki.root384, scheme: 0x0403},
		{name: "RSA root -> P-384 intermediate -> P-384 leaf, ecdsa_secp384r1_sha384, pion SingleCaDer", mode: "classic", group: 0x001D,
			cert: pki.chain(pki.leaf384, pki.int384ByRSA), anchor: pki.rsaRoot, scheme: 0x0503},
		{name: "P-384 chain against an unrelated P-384 root is rejected", mode: "hybrid", group: 0x11EC,
			cert: pki.chain(pki.leaf384, pki.int384), anchor: pki.otherRoot, fail: "bad_certificate"},
		{name: "P-384 leaf under an impostor intermediate (same name, other key) is rejected", mode: "hybrid", group: 0x11EC,
			cert: pki.chain(pki.leaf384, pki.impostorInt), anchor: pki.root384, fail: "bad_certificate"},
	}
	for _, suite := range []uint16{tls.TLS_AES_128_GCM_SHA256, tls.TLS_CHACHA20_POLY1305_SHA256, tls.TLS_AES_256_GCM_SHA384} {
		cases = append(cases, hcase{name: tls.CipherSuiteName(suite) + " exporter", mode: "classic", group: 0x001D, suite: suite})
	}
	failures := 0
	for _, c := range cases {
		fmt.Println(c.name)
		if err := handshake(c); err != nil {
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

// pki holds a freshly generated test PKI: a P-384 root and an RSA-2048 root,
// one P-384 intermediate key certified by both, P-384 and P-256 leaves for
// example.com, an unrelated P-384 root and an impostor intermediate.
type pkiSet struct {
	root384, rsaRoot, otherRoot      []byte
	int384, int384ByRSA, impostorInt []byte
	leaf384, leaf256                 []byte
	leaf384Key, leaf256Key           crypto.Signer
}

func (p *pkiSet) chain(leaf, inter []byte) *tls.Certificate {
	key := p.leaf384Key
	if bytes.Equal(leaf, p.leaf256) {
		key = p.leaf256Key
	}
	return &tls.Certificate{Certificate: [][]byte{leaf, inter}, PrivateKey: key}
}

func mustKey[T any](k T, err error) T {
	if err != nil {
		panic(err)
	}
	return k
}

func issue(tmpl, parent *x509.Certificate, pub, priv any) ([]byte, *x509.Certificate) {
	der := mustKey(x509.CreateCertificate(rand.Reader, tmpl, parent, pub, priv))
	return der, mustKey(x509.ParseCertificate(der))
}

func caTmpl(cn string, serial int64, pathZero bool, alg x509.SignatureAlgorithm) *x509.Certificate {
	return &x509.Certificate{
		SerialNumber: big.NewInt(serial), Subject: pkix.Name{CommonName: cn},
		NotBefore: time.Now().Add(-time.Hour), NotAfter: time.Now().Add(24 * time.Hour),
		IsCA: true, BasicConstraintsValid: true, MaxPathLenZero: pathZero,
		KeyUsage: x509.KeyUsageCertSign | x509.KeyUsageCRLSign, SignatureAlgorithm: alg,
	}
}

func leafTmpl(serial int64) *x509.Certificate {
	return &x509.Certificate{
		SerialNumber: big.NewInt(serial), Subject: pkix.Name{CommonName: "example.com"},
		NotBefore: time.Now().Add(-time.Hour), NotAfter: time.Now().Add(24 * time.Hour),
		BasicConstraintsValid: true, KeyUsage: x509.KeyUsageDigitalSignature,
		ExtKeyUsage: []x509.ExtKeyUsage{x509.ExtKeyUsageServerAuth}, DNSNames: []string{"example.com"},
		SignatureAlgorithm: x509.ECDSAWithSHA384,
	}
}

func newPKI() *pkiSet {
	rootKey := mustKey(ecdsa.GenerateKey(elliptic.P384(), rand.Reader))
	otherKey := mustKey(ecdsa.GenerateKey(elliptic.P384(), rand.Reader))
	intKey := mustKey(ecdsa.GenerateKey(elliptic.P384(), rand.Reader))
	impKey := mustKey(ecdsa.GenerateKey(elliptic.P384(), rand.Reader))
	rsaKey := mustKey(rsa.GenerateKey(rand.Reader, 2048))
	l384 := mustKey(ecdsa.GenerateKey(elliptic.P384(), rand.Reader))
	l256 := mustKey(ecdsa.GenerateKey(elliptic.P256(), rand.Reader))
	p := &pkiSet{leaf384Key: l384, leaf256Key: l256}
	rt := caTmpl("Interop P-384 Root CA", 1, false, x509.ECDSAWithSHA384)
	var root, inter *x509.Certificate
	p.root384, root = issue(rt, rt, &rootKey.PublicKey, rootKey)
	ot := caTmpl("Interop P-384 Root CA", 2, false, x509.ECDSAWithSHA384)
	p.otherRoot, _ = issue(ot, ot, &otherKey.PublicKey, otherKey)
	p.int384, inter = issue(caTmpl("Interop P-384 Intermediate CA", 3, true, x509.ECDSAWithSHA384), root, &intKey.PublicKey, rootKey)
	rr := caTmpl("Interop RSA Root CA", 4, false, x509.SHA256WithRSA)
	var rsaRoot *x509.Certificate
	p.rsaRoot, rsaRoot = issue(rr, rr, &rsaKey.PublicKey, rsaKey)
	p.int384ByRSA, _ = issue(caTmpl("Interop P-384 Intermediate CA", 5, true, x509.SHA256WithRSA), rsaRoot, &intKey.PublicKey, rsaKey)
	// Same subject as the real intermediate, but a different, self-signed key.
	impRoot := caTmpl("Interop P-384 Intermediate CA", 6, true, x509.ECDSAWithSHA384)
	p.impostorInt, _ = issue(impRoot, impRoot, &impKey.PublicKey, impKey)
	p.leaf384, _ = issue(leafTmpl(7), inter, &l384.PublicKey, intKey)
	p.leaf256, _ = issue(leafTmpl(8), inter, &l256.PublicKey, intKey)
	return p
}
