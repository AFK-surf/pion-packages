package main

// Encrypted ClientHello (RFC 9849) against a real crypto/tls server: acceptance,
// acceptance across a HelloRetryRequest, an authenticated rejection followed by
// one retry with the server's configurations, and a rejection by a server that
// cannot authenticate as the public name.

import (
	"bytes"
	"crypto/ecdh"
	"crypto/ecdsa"
	"crypto/elliptic"
	"crypto/rand"
	"crypto/tls"
	"crypto/x509"
	"crypto/x509/pkix"
	"encoding/binary"
	"errors"
	"fmt"
	"math/big"
	"net"
	"slices"
	"strings"
	"time"
)

const (
	echInner  = "secret.example.com"
	echPublic = "public.example.net"
	echALPN   = "private-protocol/7"
)

// echKey generates a server key and its serialized ECHConfig.
func echKey(id byte, publicName string, aead uint16) tls.EncryptedClientHelloKey {
	key := mustKey(ecdh.X25519().GenerateKey(rand.Reader))
	pub := key.PublicKey().Bytes()
	c := []byte{id}
	c = binary.BigEndian.AppendUint16(c, 0x0020)
	c = binary.BigEndian.AppendUint16(c, uint16(len(pub)))
	c = append(c, pub...)
	c = append(c, 0, 4, 0, 1)
	c = binary.BigEndian.AppendUint16(c, aead)
	c = append(c, 64, byte(len(publicName)))
	c = append(c, publicName...)
	c = append(c, 0, 0)
	config := binary.BigEndian.AppendUint16(nil, 0xfe0d)
	config = binary.BigEndian.AppendUint16(config, uint16(len(c)))
	return tls.EncryptedClientHelloKey{Config: append(config, c...), PrivateKey: key.Bytes(), SendAsRetry: true}
}

func echList(keys ...tls.EncryptedClientHelloKey) []byte {
	var all []byte
	for _, k := range keys {
		all = append(all, k.Config...)
	}
	return append(binary.BigEndian.AppendUint16(nil, uint16(len(all))), all...)
}

// echPKI is one CA with a certificate per server name.
type echPKI struct {
	ca    []byte
	certs map[string]*tls.Certificate
}

func newEchPKI(names ...string) *echPKI {
	caKey := mustKey(ecdsa.GenerateKey(elliptic.P256(), rand.Reader))
	ct := caTmpl("ECH Interop CA", 1, false, x509.ECDSAWithSHA256)
	der, ca := issue(ct, ct, &caKey.PublicKey, caKey)
	p := &echPKI{ca: der, certs: map[string]*tls.Certificate{}}
	for i, name := range names {
		key := mustKey(ecdsa.GenerateKey(elliptic.P256(), rand.Reader))
		leaf, _ := issue(&x509.Certificate{
			SerialNumber: big.NewInt(int64(i + 2)), Subject: pkix.Name{CommonName: name},
			NotBefore: time.Now().Add(-time.Hour), NotAfter: time.Now().Add(24 * time.Hour),
			BasicConstraintsValid: true, KeyUsage: x509.KeyUsageDigitalSignature,
			ExtKeyUsage: []x509.ExtKeyUsage{x509.ExtKeyUsageServerAuth}, DNSNames: []string{name},
		}, ca, &key.PublicKey, caKey)
		p.certs[name] = &tls.Certificate{Certificate: [][]byte{leaf}, PrivateKey: key}
	}
	return p
}

type echRun struct {
	// Everything the client wrote.
	sent []byte
	// What the server negotiated, or its handshake or read error.
	state     tls.ConnectionState
	serverErr error
	// Application bytes the server received.
	received []byte
	last     result
	hellos   [][2]int
	// Client certificates the server got.
	clientCerts int
	// Protocols and extension types of the ClientHello the server used.
	protos     []string
	extensions []uint16
}

type echServer struct {
	pki    *echPKI
	keys   []tls.EncryptedClientHelloKey
	curves []tls.CurveID
	// Present this certificate whatever the server name is.
	always *tls.Certificate
	// Ask for a client certificate.
	request bool
}

// connect runs one connection to a fresh server and, when the handshake
// succeeds, one request and response.
func (s echServer) connect(list []byte) (*echRun, error) {
	run := &echRun{}
	cfg := &tls.Config{
		MinVersion: tls.VersionTLS13, CurvePreferences: s.curves, EncryptedClientHelloKeys: s.keys,
		NextProtos: []string{echALPN},
		GetCertificate: func(h *tls.ClientHelloInfo) (*tls.Certificate, error) {
			run.protos, run.extensions = h.SupportedProtos, h.Extensions
			if s.always != nil {
				return s.always, nil
			}
			if c := s.pki.certs[h.ServerName]; c != nil {
				return c, nil
			}
			return nil, fmt.Errorf("no certificate for %q", h.ServerName)
		},
	}
	if s.request {
		cfg.ClientAuth = tls.RequestClientCert
	}
	client, server := net.Pipe()
	defer client.Close()
	served := make(chan struct{})
	go func() {
		defer close(served)
		defer server.Close()
		conn := tls.Server(server, cfg)
		if run.serverErr = conn.Handshake(); run.serverErr != nil {
			return
		}
		run.state = conn.ConnectionState()
		run.clientCerts = len(run.state.PeerCertificates)
		buf := make([]byte, 256)
		n, err := conn.Read(buf)
		run.received = append(run.received, buf[:n]...)
		if err != nil {
			run.serverErr = err
			return
		}
		_, run.serverErr = conn.Write(append([]byte("pong: "), buf[:n]...))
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
	send := func(rs ...[]byte) {
		for _, b := range rs {
			run.sent = append(run.sent, b...)
			client.Write(b)
		}
	}
	// Let the server read the last flight, and write its session tickets, before
	// the pipe closes.
	finish := func() {
		select {
		case <-served:
		case <-time.After(5 * time.Second):
		}
		client.Close()
		<-served
	}
	p := &pion{}
	if r := p.call("ECH %x %x %x %s", list, random(32), random(32), echInner); r.status != "OK" {
		return nil, errors.New("ECH: " + r.status)
	}
	if r := p.call("INIT hybrid-hrr %x %x %x - %x %d", random(32), random(32), random(64), s.pki.ca, time.Now().Unix()); r.status != "OK" {
		return nil, errors.New("INIT: " + r.status)
	}
	r := p.call("START")
	var wire []byte
	for i := 0; i < 4 && r.connected == ""; i++ {
		send(r.tx...)
		in := collect(chunks, 5*time.Second)
		if len(in) == 0 {
			finish()
			return nil, fmt.Errorf("the server sent nothing: %v", run.serverErr)
		}
		wire = append(wire, in...)
		run.hellos = serverHellos(wire)
		r = p.call("RECV %x", in)
		if r.status != "OK" {
			// Try to write anyway: the client must refuse.
			if w := p.call("WRITE %x", "must not leave"); w.status == "OK" || len(w.tx) != 0 {
				finish()
				return nil, errors.New("the client wrote application data after a failure")
			}
			send(r.alert)
			finish()
			run.last = r
			return run, nil
		}
	}
	run.last = r
	if r.connected == "" {
		finish()
		return nil, errors.New("no connection")
	}
	send(r.tx...)
	send(p.call("WRITE %x", "ping").tx...)
	in := collect(chunks, 5*time.Second)
	reply := p.call("RECV %x", in)
	finish()
	if run.serverErr != nil {
		return nil, fmt.Errorf("server: %v", run.serverErr)
	}
	if got := string(bytes.Join(reply.app, nil)); got != "pong: ping" {
		return nil, fmt.Errorf("application data %q (%s)", got, reply.status)
	}
	return run, nil
}

// outerHellos returns the server_name of every ClientHello on the wire and the
// length of the HPKE enc in its encrypted_client_hello extension.
func outerHellos(sent []byte) (names []string, enc []int) {
	for p := 0; p+5 <= len(sent); {
		n := int(binary.BigEndian.Uint16(sent[p+3:]))
		rec := sent[p+5 : p+5+n]
		if sent[p] == 22 && rec[0] == 1 {
			q := 4 + 34
			q += 1 + int(rec[q])
			q += 2 + int(binary.BigEndian.Uint16(rec[q:]))
			q += 1 + int(rec[q])
			q += 2
			for q+4 <= len(rec) {
				l := int(binary.BigEndian.Uint16(rec[q+2:]))
				body := rec[q+4 : q+4+l]
				switch binary.BigEndian.Uint16(rec[q:]) {
				case 0:
					names = append(names, string(body[5:]))
				case 0xfe0d:
					enc = append(enc, int(binary.BigEndian.Uint16(body[6:])))
				}
				q += 4 + l
			}
		}
		p += 5 + n
	}
	return names, enc
}

// wantHidden checks that only the public name was visible in n ClientHellos.
func (r *echRun) wantHidden(n int) error {
	names, enc := outerHellos(r.sent)
	if len(names) != n || len(enc) != n {
		return fmt.Errorf("%d ClientHello names, %d ECH extensions, want %d", len(names), len(enc), n)
	}
	for i, name := range names {
		if name != echPublic {
			return fmt.Errorf("outer server_name %q", name)
		}
		if i == 0 && enc[i] != 32 {
			return fmt.Errorf("enc of the first hello is %d bytes", enc[i])
		}
	}
	for _, text := range []string{"secret", "private-protocol", "raw-extension-marker"} {
		if bytes.Contains(r.sent, []byte(text)) {
			return fmt.Errorf("%q is on the wire", text)
		}
	}
	return nil
}

func (r *echRun) wantAccepted(hellos int) error {
	if !r.last.ech || !r.state.ECHAccepted || r.state.ServerName != echInner {
		return fmt.Errorf("client accepted=%v, server accepted=%v, server name %q", r.last.ech, r.state.ECHAccepted, r.state.ServerName)
	}
	if !slices.Equal(r.protos, []string{echALPN}) || r.state.NegotiatedProtocol != echALPN || !slices.Contains(r.extensions, 0x1234) {
		return fmt.Errorf("inner hello: ALPN %q, negotiated %q, extensions %v", r.protos, r.state.NegotiatedProtocol, r.extensions)
	}
	return r.wantHidden(hellos)
}

func echAccept() error {
	for _, aead := range []uint16{1, 2, 3} {
		key := echKey(byte(aead), echPublic, aead)
		run, err := echServer{pki: newEchPKI(echInner, echPublic), keys: []tls.EncryptedClientHelloKey{key}}.connect(echList(key))
		if err != nil {
			return err
		}
		if err := run.wantAccepted(1); err != nil {
			return err
		}
		fmt.Printf("  HPKE AEAD %d: server name %q, wire name %q, %d-byte ClientHelloOuter record\n",
			aead, run.state.ServerName, echPublic, 5+int(binary.BigEndian.Uint16(run.sent[3:])))
	}
	return nil
}

func echRetryRequest() error {
	key := echKey(9, echPublic, 1)
	run, err := echServer{
		pki: newEchPKI(echInner, echPublic), keys: []tls.EncryptedClientHelloKey{key}, curves: []tls.CurveID{tls.X25519},
	}.connect(echList(key))
	if err != nil {
		return err
	}
	if len(run.hellos) != 2 || run.hellos[0][1] != 1 {
		return fmt.Errorf("no HelloRetryRequest on the wire: %v", run.hellos)
	}
	if err := run.wantAccepted(2); err != nil {
		return err
	}
	_, enc := outerHellos(run.sent)
	if enc[1] != 0 {
		return fmt.Errorf("enc of the second hello is %d bytes", enc[1])
	}
	fmt.Printf("  %s; enc lengths %v; server name %q\n", describe(run.hellos), enc, run.state.ServerName)
	return nil
}

func echReject() error {
	for _, request := range []bool{false, true} {
		stale, fresh := echKey(1, echPublic, 1), echKey(2, echPublic, 1)
		srv := echServer{pki: newEchPKI(echInner, echPublic), keys: []tls.EncryptedClientHelloKey{fresh}, request: request}
		run, err := srv.connect(echList(stale))
		if err != nil {
			return err
		}
		if err := run.wantHidden(1); err != nil {
			return err
		}
		if run.last.connected != "" || run.last.retry != fmt.Sprintf("%x", echList(fresh)) {
			return fmt.Errorf("retry configurations %q (%s)", run.last.retry, run.last.status)
		}
		// crypto/tls finishes the outer handshake and then reads the alert.
		if run.serverErr == nil || !strings.Contains(run.serverErr.Error(), "encrypted client hello required") {
			return fmt.Errorf("server error %v, want ech_required", run.serverErr)
		}
		if !run.state.HandshakeComplete || run.state.ECHAccepted || run.state.ServerName != echPublic {
			return fmt.Errorf("outer handshake: complete=%v accepted=%v name=%q", run.state.HandshakeComplete, run.state.ECHAccepted, run.state.ServerName)
		}
		if len(run.protos) != 0 || slices.Contains(run.extensions, 0x1234) {
			return fmt.Errorf("outer hello: ALPN %q, extensions %v", run.protos, run.extensions)
		}
		if len(run.received) != 0 || run.clientCerts != 0 {
			return fmt.Errorf("server received %d bytes and %d certificates", len(run.received), run.clientCerts)
		}
		again, err := srv.connect(mustHex(run.last.retry))
		if err != nil {
			return fmt.Errorf("retry: %v", err)
		}
		if err := again.wantAccepted(1); err != nil {
			return fmt.Errorf("retry: %v", err)
		}
		fmt.Printf("  client certificate requested=%v: server saw %q and 0 application bytes; retry accepted for %q\n",
			request, run.serverErr, again.state.ServerName)
	}
	return nil
}

func echForged() error {
	stale, attacker := echKey(1, echPublic, 1), echKey(2, echPublic, 1)
	pki, rogue := newEchPKI(echInner, echPublic), newEchPKI(echPublic)
	for _, c := range []struct {
		name string
		cert *tls.Certificate
	}{{"trusted certificate for another name", pki.certs[echInner]}, {"public name under an untrusted CA", rogue.certs[echPublic]}} {
		run, err := echServer{pki: pki, keys: []tls.EncryptedClientHelloKey{attacker}, always: c.cert}.connect(echList(stale))
		if err != nil {
			return err
		}
		if err := run.wantHidden(1); err != nil {
			return err
		}
		if run.last.retry != "" || !strings.Contains(run.last.status, "bad_certificate") {
			return fmt.Errorf("%s: status %q, retry configurations %q", c.name, run.last.status, run.last.retry)
		}
		if run.serverErr == nil || run.state.HandshakeComplete || len(run.received) != 0 {
			return fmt.Errorf("%s: the server finished the handshake", c.name)
		}
		fmt.Printf("  %s: %s; server saw %q\n", c.name, run.last.status, run.serverErr)
	}
	return nil
}

func echCases() int {
	failures := 0
	for _, c := range []struct {
		name string
		run  func() error
	}{
		{"ECH accepted", echAccept},
		{"ECH accepted after HelloRetryRequest", echRetryRequest},
		{"ECH rejected by the authenticated public name, then one retry", echReject},
		{"ECH rejected without authentication", echForged},
	} {
		fmt.Println(c.name)
		if err := c.run(); err != nil {
			failures++
			fmt.Println("  FAIL:", err)
			continue
		}
		fmt.Println("  PASS")
	}
	if failures > 0 {
		fmt.Printf("%d ECH case(s) failed\n", failures)
		return 1
	}
	fmt.Println("all crypto/tls ECH cases passed")
	return 0
}
