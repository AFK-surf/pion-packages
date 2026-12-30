// Real QUIC v1 + HTTP/3 interoperability suite against quic-go v0.54.1.
package main

import (
	"bufio"
	"bytes"
	"context"
	"crypto/ed25519"
	"crypto/rand"
	"crypto/sha256"
	"crypto/tls"
	"crypto/x509"
	"crypto/x509/pkix"
	"encoding/binary"
	"encoding/hex"
	"errors"
	"flag"
	"fmt"
	"io"
	"math/big"
	"net"
	"net/http"
	"os"
	"os/exec"
	"strconv"
	"strings"
	"sync"
	"time"

	"github.com/quic-go/qpack"
	"github.com/quic-go/quic-go"
	"github.com/quic-go/quic-go/http3"
	"github.com/quic-go/quic-go/quicvarint"
)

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

type headerKV struct {
	name, value string
}

type h3Resp struct {
	headers  []headerKV
	data     bytes.Buffer
	capsules []struct {
		kind    uint64
		payload []byte
	}
	datagrams [][]byte
	finished  bool
	reqErr    *struct {
		code uint64
		msg  string
	}
}

type h3Driver struct {
	in          io.WriteCloser
	out         *bufio.Scanner
	udp         *net.UDPConn
	base        time.Time
	deadline    time.Time
	timer       time.Time
	confirmed   bool
	gotSettings bool
	extConnect  bool
	h3Datagram  bool
	openedID    uint64
	streams     map[uint64]*h3Resp
	connErr     *struct {
		code uint64
		msg  string
	}
}

func (d *h3Driver) resp(sid uint64) *h3Resp {
	r, ok := d.streams[sid]
	if !ok {
		r = &h3Resp{}
		d.streams[sid] = r
	}
	return r
}

func (d *h3Driver) call(cmd string, args ...any) {
	if time.Now().After(d.deadline) {
		panic("http3 interop deadline exceeded")
	}
	line := fmt.Sprintf("%s %d", cmd, time.Since(d.base).Milliseconds())
	for _, a := range args {
		line += fmt.Sprintf(" %v", a)
	}
	_, err := fmt.Fprintln(d.in, line)
	check(err)
	d.timer = time.Time{}
	for d.out.Scan() {
		txt := d.out.Text()
		if txt == "END" {
			return
		}
		d.effect(strings.SplitN(txt, " ", 2))
	}
	panic(fmt.Sprintf("Pion driver exited during %q: %v", cmd, d.out.Err()))
}

func unhexStr(s string) string {
	return string(must(hex.DecodeString(s)))
}

func (d *h3Driver) effect(parts []string) {
	switch parts[0] {
	case "TX":
		_, err := d.udp.Write(must(hex.DecodeString(parts[1])))
		check(err)
	case "TIMER":
		t := must(strconv.ParseInt(parts[1], 10, 64))
		d.timer = d.base.Add(time.Duration(t) * time.Millisecond)
	case "TLS":
	case "CONFIRMED":
		d.confirmed = true
	case "H3_SETTINGS":
		fs := strings.Fields(parts[1])
		d.gotSettings = true
		d.extConnect = fs[0] == "1"
		d.h3Datagram = fs[1] == "1"
	case "REQ_OPEN":
		d.openedID = must(strconv.ParseUint(parts[1], 10, 64))
	case "H3_HEADERS":
		fs := strings.SplitN(parts[1], " ", 3)
		sid := must(strconv.ParseUint(fs[0], 10, 64))
		r := d.resp(sid)
		if len(fs) == 3 && fs[2] != "" {
			for _, pair := range strings.Split(fs[2], ",") {
				kv := strings.SplitN(pair, ":", 2)
				r.headers = append(r.headers, headerKV{name: unhexStr(kv[0]), value: unhexStr(kv[1])})
			}
		}
		if fs[1] == "1" {
			r.finished = true
		}
	case "H3_DATA":
		fs := strings.SplitN(parts[1], " ", 3)
		sid := must(strconv.ParseUint(fs[0], 10, 64))
		r := d.resp(sid)
		if fs[2] != "-" {
			r.data.Write(must(hex.DecodeString(fs[2])))
		}
		if fs[1] == "1" {
			r.finished = true
		}
	case "H3_CAPSULE":
		fs := strings.SplitN(parts[1], " ", 3)
		sid := must(strconv.ParseUint(fs[0], 10, 64))
		kind := must(strconv.ParseUint(fs[1], 10, 64))
		var payload []byte
		if fs[2] != "-" {
			payload = must(hex.DecodeString(fs[2]))
		}
		d.resp(sid).capsules = append(d.resp(sid).capsules, struct {
			kind    uint64
			payload []byte
		}{kind: kind, payload: payload})
	case "H3_DATAGRAM":
		fs := strings.SplitN(parts[1], " ", 2)
		sid := must(strconv.ParseUint(fs[0], 10, 64))
		var payload []byte
		if fs[1] != "-" {
			payload = must(hex.DecodeString(fs[1]))
		}
		d.resp(sid).datagrams = append(d.resp(sid).datagrams, payload)
	case "H3_FINISHED":
		sid := must(strconv.ParseUint(parts[1], 10, 64))
		d.resp(sid).finished = true
	case "H3_REQ_ERR":
		fs := strings.SplitN(parts[1], " ", 3)
		sid := must(strconv.ParseUint(fs[0], 10, 64))
		code := must(strconv.ParseUint(fs[1], 10, 64))
		d.resp(sid).reqErr = &struct {
			code uint64
			msg  string
		}{code: code, msg: unhexStr(fs[2])}
	case "H3_CONN_ERR":
		fs := strings.SplitN(parts[1], " ", 2)
		code := must(strconv.ParseUint(fs[0], 10, 64))
		d.connErr = &struct {
			code uint64
			msg  string
		}{code: code, msg: unhexStr(fs[1])}
	case "H3_CLOSE_TX", "QUIC_CLOSED":
	default:
		panic("unexpected effect: " + strings.Join(parts, " "))
	}
}

func (d *h3Driver) step() {
	deadline := d.deadline
	if !d.timer.IsZero() && d.timer.Before(deadline) {
		deadline = d.timer
	}
	check(d.udp.SetReadDeadline(deadline))
	var pkt [65536]byte
	n, err := d.udp.Read(pkt[:])
	if err != nil {
		var ne net.Error
		if errors.As(err, &ne) && ne.Timeout() {
			d.call("TICK")
			return
		}
		panic(err)
	}
	d.call("RX", hex.EncodeToString(pkt[:n]))
}

func startClient(ctx context.Context, pion string, udpAddr *net.UDPAddr, pin [32]byte, maxField int) (*h3Driver, func()) {
	client := must(net.DialUDP("udp4", nil, udpAddr))
	check(client.SetReadBuffer(1024 * 1024))
	cmd := exec.CommandContext(ctx, "stdbuf", "-oL", pion)
	in := must(cmd.StdinPipe())
	out := must(cmd.StdoutPipe())
	cmd.Stderr = os.Stderr
	check(cmd.Start())
	cleanup := func() {
		_ = in.Close()
		_ = cmd.Wait()
		_ = client.Close()
	}
	deadline, _ := ctx.Deadline()
	d := &h3Driver{
		in: in, out: bufio.NewScanner(out), udp: client,
		base: time.Now(), deadline: deadline,
		streams: make(map[uint64]*h3Resp),
	}
	d.out.Buffer(make([]byte, 64*1024), 4*1024*1024)
	d.call("START",
		hex.EncodeToString(pin[:]),
		hex.EncodeToString(randomBytes(32)),
		hex.EncodeToString(randomBytes(32)),
		hex.EncodeToString(randomBytes(8)),
		hex.EncodeToString(randomBytes(8)),
		maxField,
		time.Now().Unix(),
	)
	for !d.confirmed || !d.gotSettings {
		d.step()
	}
	return d, cleanup
}

func newQUICListener(cert tls.Certificate) (*net.UDPConn, *quic.Listener) {
	udp := must(net.ListenUDP("udp4", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)}))
	tr := &quic.Transport{Conn: udp}
	ln := must(tr.Listen(&tls.Config{
		MinVersion: tls.VersionTLS13, Certificates: []tls.Certificate{cert},
		NextProtos: []string{"h3"}, CurvePreferences: []tls.CurveID{tls.X25519},
		SessionTicketsDisabled: true,
	}, &quic.Config{
		Versions:                []quic.Version{quic.Version1},
		EnableDatagrams:         true,
		DisablePathMTUDiscovery: true,
	}))
	return udp, ln
}

// Scenario 1: Real quic-go http3.Server (SETTINGS, concurrent GET/POST >4KB window, CANCEL, Extended CONNECT, Capsule, HTTP/3 Datagram).
func runHTTP3ServerInterop(pion string) {
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	cert, pin := newCertificate()
	udp, ln := newQUICListener(cert)
	defer udp.Close()
	defer ln.Close()

	var slowStarted = make(chan struct{})
	var slowCancelled sync.WaitGroup
	slowCancelled.Add(1)
	mux := http.NewServeMux()
	mux.HandleFunc("/hello", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("content-type", "text/plain")
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write([]byte("hello-http3-quic-go"))
	})
	mux.HandleFunc("/echo", func(w http.ResponseWriter, r *http.Request) {
		body := must(io.ReadAll(r.Body))
		w.Header().Set("x-echo-len", strconv.Itoa(len(body)))
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write(body)
	})
	mux.HandleFunc("/slow", func(w http.ResponseWriter, r *http.Request) {
		buf := make([]byte, 7)
		_, _ = io.ReadFull(r.Body, buf)
		close(slowStarted)
		_, _ = io.ReadAll(r.Body)
		slowCancelled.Done()
	})
	mux.HandleFunc("/.well-known/masque/udp/192.0.2.1/443/", func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodConnect || r.Proto != "connect-udp" {
			http.Error(w, "expected extended CONNECT", http.StatusBadRequest)
			return
		}
		w.WriteHeader(http.StatusOK)
		w.(http.Flusher).Flush()
		hstr := w.(http3.HTTPStreamer).HTTPStream()
		ct, rd, err := http3.ParseCapsule(bufio.NewReader(hstr))
		check(err)
		capPayload := must(io.ReadAll(rd))
		if ct != 0 || hex.EncodeToString(capPayload) != "cafebabe0102" {
			panic(fmt.Sprintf("unexpected client capsule: kind=%d payload=%x", ct, capPayload))
		}
		var capOut bytes.Buffer
		check(http3.WriteCapsule(&capOut, 0, []byte{0xde, 0xad, 0xbe, 0xef}))
		check(http3.WriteCapsule(&capOut, 7, []byte{0x01, 0x02, 0x03}))
		// Fragment across multiple HTTP/3 DATA frames to stress Capsule reassembly.
		capWire := capOut.Bytes()
		for i := 0; i < len(capWire); i += 2 {
			end := min(len(capWire), i+2)
			_, err = hstr.Write(capWire[i:end])
			check(err)
		}

		dg := must(hstr.ReceiveDatagram(ctx))
		if hex.EncodeToString(dg) != "00aa55ff" {
			panic(fmt.Sprintf("unexpected HTTP/3 datagram from Pion: %x", dg))
		}
		check(hstr.SendDatagram([]byte{0x00, 0x11, 0x22, 0x33}))
	})

	srv := &http3.Server{EnableDatagrams: true, Handler: mux}
	srvDone := make(chan error, 1)
	go func() {
		conn, err := ln.Accept(ctx)
		if err != nil {
			srvDone <- err
			return
		}
		srvDone <- srv.ServeQUICConn(conn)
	}()

	d, cleanup := startClient(ctx, pion, udp.LocalAddr().(*net.UDPAddr), pin, 65536)
	defer cleanup()
	if !d.extConnect || !d.h3Datagram {
		panic(fmt.Sprintf("expected Extended CONNECT & H3 Datagram settings from quic-go, got ec=%v dg=%v", d.extConnect, d.h3Datagram))
	}

	// Open concurrent GET, large 24KB POST (6x initial 4096 flow-control window), and cancellable POST.
	d.call("REQ", "GET", "/hello", "-", 1)
	sidHello := d.openedID

	echoBody := make([]byte, 24*1024)
	for i := range echoBody {
		echoBody[i] = byte(i*13 + 5)
	}
	d.call("REQ", "POST", "/echo", hex.EncodeToString(echoBody), 1)
	sidEcho := d.openedID

	d.call("REQ", "POST", "/slow", hex.EncodeToString([]byte("partial")), 0)
	sidSlow := d.openedID
	for {
		select {
		case <-slowStarted:
			goto slowReady
		default:
			d.step()
		}
	}
slowReady:
	d.call("CANCEL", sidSlow, 0x010c)

	d.call("CONNECT_UDP", "/.well-known/masque/udp/192.0.2.1/443/")
	sidConnect := d.openedID

	for len(d.resp(sidConnect).headers) == 0 {
		d.step()
	}
	d.call("SEND_CAPSULE", sidConnect, 0, "cafebabe0102")
	d.call("SEND_DATAGRAM", sidConnect, "00aa55ff")

	for !(d.resp(sidHello).finished && d.resp(sidEcho).finished && len(d.resp(sidConnect).capsules) >= 2 && len(d.resp(sidConnect).datagrams) >= 1) {
		d.step()
	}

	if d.resp(sidHello).data.String() != "hello-http3-quic-go" {
		panic("GET /hello body mismatch: " + d.resp(sidHello).data.String())
	}
	if !bytes.Equal(d.resp(sidEcho).data.Bytes(), echoBody) {
		panic(fmt.Sprintf("POST /echo mismatch: got %d bytes, want %d", d.resp(sidEcho).data.Len(), len(echoBody)))
	}
	rc := d.resp(sidConnect)
	if rc.capsules[0].kind != 0 || hex.EncodeToString(rc.capsules[0].payload) != "deadbeef" ||
		rc.capsules[1].kind != 7 || hex.EncodeToString(rc.capsules[1].payload) != "010203" {
		panic(fmt.Sprintf("capsule mismatch: %+v", rc.capsules))
	}
	if hex.EncodeToString(rc.datagrams[0]) != "00112233" {
		panic(fmt.Sprintf("datagram mismatch: %x", rc.datagrams[0]))
	}
	slowCancelled.Wait()
	d.call("CLOSE")
	_ = <-srvDone
	fmt.Println("http3_server_core PASS (SETTINGS, GET, 24KB POST credit return, CANCEL isolation, Extended CONNECT, Capsule, Quarter-ID Datagram)")
}

func appendH3Frame(ftype uint64, payload []byte) []byte {
	out := quicvarint.Append(nil, ftype)
	out = quicvarint.Append(out, uint64(len(payload)))
	return append(out, payload...)
}

func appendSettingsFrame(ec, dg bool) []byte {
	var body []byte
	if ec {
		body = quicvarint.Append(body, 0x08)
		body = quicvarint.Append(body, 1)
	}
	if dg {
		body = quicvarint.Append(body, 0x33)
		body = quicvarint.Append(body, 1)
	}
	return appendH3Frame(0x04, body)
}

func qpackStaticWireBytes() ([]byte, []qpack.HeaderField) {
	var raw bytes.Buffer
	enc := qpack.NewEncoder(&raw)
	fields := []qpack.HeaderField{{Name: ":status", Value: "200"}}
	// Exercise non-pseudo RFC 9204 static entries from quic-go/qpack across every bucket.
	samples := []qpack.HeaderField{
		{Name: "age", Value: "0"},
		{Name: "content-length", Value: "0"},
		{Name: "date", Value: "Tue, 01 Dec 2026 00:00:00 GMT"},
		{Name: "accept-encoding", Value: "gzip, deflate, br"},
		{Name: "accept-ranges", Value: "bytes"},
		{Name: "access-control-allow-credentials", Value: "TRUE"},
		{Name: "access-control-allow-origin", Value: "*"},
		{Name: "cache-control", Value: "no-cache"},
		{Name: "cache-control", Value: "max-age=0"},
		{Name: "content-encoding", Value: "br"},
		{Name: "content-encoding", Value: "gzip"},
		{Name: "content-type", Value: "application/json"},
		{Name: "content-type", Value: "text/plain;charset=utf-8"},
		{Name: "server", Value: "quic-go"},
		{Name: "vary", Value: "accept-encoding"},
		{Name: "x-content-type-options", Value: "nosniff"},
		{Name: "x-frame-options", Value: "deny"},
		{Name: "x-xss-protection", Value: "1; mode=block"},
		{Name: "alt-svc", Value: "clear"},
		{Name: "strict-transport-security", Value: "max-age=31536000"},
	}
	fields = append(fields, samples...)
	for _, hf := range fields {
		check(enc.WriteField(hf))
	}
	check(enc.Close())
	return raw.Bytes(), fields
}

// Scenario 2: Fragmented qpack static cross-check + duplicate SETTINGS -> H3_FRAME_UNEXPECTED (261).
func runWireComplianceAndDuplicateSettings(pion string) {
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	cert, pin := newCertificate()
	udp, ln := newQUICListener(cert)
	defer udp.Close()
	defer ln.Close()

	qblock, expected := qpackStaticWireBytes()
	headersFrame := appendH3Frame(0x01, qblock)
	// Test non-1xx RFC 9204 static statuses + multi-header (103 -> 100 -> 200) interim-then-final sequence.
	staticStatuses := []string{"200", "304", "404", "503", "204", "206", "302", "400", "403", "421", "425", "500"}

	srvDone := make(chan error, 1)
	go func() {
		conn, err := ln.Accept(ctx)
		if err != nil {
			srvDone <- err
			return
		}
		ctrl, err := conn.OpenUniStreamSync(ctx)
		if err != nil {
			srvDone <- err
			return
		}
		ctrlInit := append(quicvarint.Append(nil, 0x00), appendSettingsFrame(true, true)...)
		_, err = ctrl.Write(ctrlInit)
		check(err)

		// Serve 1 stream with full static samples (fragmented 3 bytes at a time), 1 interim 103+200 stream, 12 static status streams,
		// 1 103->FIN negative stream, and 1 403 Extended CONNECT + DATA negative stream.
		for i := 0; i < 4+len(staticStatuses); i++ {
			str, err := conn.AcceptStream(ctx)
			check(err)
			if i == 0 {
				for off := 0; off < len(headersFrame); off += 3 {
					end := min(len(headersFrame), off+3)
					_, err = str.Write(headersFrame[off:end])
					check(err)
				}
			} else if i == 1 {
				for _, code := range []string{"103", "200"} {
					var b bytes.Buffer
					enc := qpack.NewEncoder(&b)
					check(enc.WriteField(qpack.HeaderField{Name: ":status", Value: code}))
					check(enc.Close())
					_, err = str.Write(appendH3Frame(0x01, b.Bytes()))
					check(err)
				}
			} else if i < 2+len(staticStatuses) {
				var b bytes.Buffer
				enc := qpack.NewEncoder(&b)
				check(enc.WriteField(qpack.HeaderField{Name: ":status", Value: staticStatuses[i-2]}))
				check(enc.Close())
				_, err = str.Write(appendH3Frame(0x01, b.Bytes()))
				check(err)
			} else if i == 2+len(staticStatuses) {
				var b bytes.Buffer
				enc := qpack.NewEncoder(&b)
				check(enc.WriteField(qpack.HeaderField{Name: ":status", Value: "103"}))
				check(enc.Close())
				_, err = str.Write(appendH3Frame(0x01, b.Bytes()))
				check(err)
			} else {
				var b bytes.Buffer
				enc := qpack.NewEncoder(&b)
				check(enc.WriteField(qpack.HeaderField{Name: ":status", Value: "403"}))
				check(enc.Close())
				payload := append(appendH3Frame(0x01, b.Bytes()), appendH3Frame(0x00, []byte{0x00, 0x04, 0xde, 0xad, 0xbe, 0xef})...)
				_, err = str.Write(payload)
				check(err)
			}
			_ = str.Close()
		}

		// Wait for client's deterministic trigger stream before injecting duplicate SETTINGS!
		_, err = conn.AcceptStream(ctx)
		check(err)
		// Inject duplicate SETTINGS frame! Pion MUST close with H3_FRAME_UNEXPECTED (0x105 = 261).
		_, err = ctrl.Write(appendSettingsFrame(false, false))
		check(err)
		<-conn.Context().Done()
		srvDone <- context.Cause(conn.Context())
	}()

	d, cleanup := startClient(ctx, pion, udp.LocalAddr().(*net.UDPAddr), pin, 65536)
	defer cleanup()

	d.call("REQ", "GET", "/static", "-", 1)
	sidMain := d.openedID
	d.call("REQ", "GET", "/interim", "-", 1)
	sidInterim := d.openedID
	statusSids := make([]uint64, len(staticStatuses))
	for i := range staticStatuses {
		d.call("REQ", "GET", "/s", "-", 1)
		statusSids[i] = d.openedID
	}
	d.call("REQ", "GET", "/103fin", "-", 1)
	sid103Fin := d.openedID
	d.call("CONNECT_UDP", "/.well-known/masque/udp/192.0.2.1/443/")
	sid403 := d.openedID

	for {
		allDone := d.resp(sidMain).finished && d.resp(sidInterim).finished &&
			d.resp(sid103Fin).reqErr != nil && d.resp(sid403).finished
		for _, sid := range statusSids {
			if !d.resp(sid).finished {
				allDone = false
			}
		}
		if allDone {
			break
		}
		d.step()
	}
	if d.resp(sid103Fin).reqErr.code != 0x010d {
		panic(fmt.Sprintf("103->FIN expected 0x010d, got 0x%x", d.resp(sid103Fin).reqErr.code))
	}
	if d.resp(sid403).reqErr != nil || len(d.resp(sid403).capsules) != 0 ||
		hex.EncodeToString(d.resp(sid403).data.Bytes()) != "0004deadbeef" {
		panic(fmt.Sprintf("403 CONNECT expected error body without capsules, got %+v", d.resp(sid403)))
	}
	ih := d.resp(sidInterim).headers
	if len(ih) != 2 || ih[0].value != "103" || ih[1].value != "200" {
		panic(fmt.Sprintf("interim 103->200 mismatch: %+v", ih))
	}
	d.call("REQ", "GET", "/trigger-dup", "-", 1)
	for d.connErr == nil {
		d.step()
	}
	if len(d.resp(sidMain).headers) != len(expected) {
		panic(fmt.Sprintf("static QPACK header count mismatch: got %d, want %d", len(d.resp(sidMain).headers), len(expected)))
	}
	for i, want := range expected {
		got := d.resp(sidMain).headers[i]
		if got.name != want.Name || got.value != want.Value {
			panic(fmt.Sprintf("QPACK mismatch at %d: got %+v, want %+v", i, got, want))
		}
	}
	for i, wantStatus := range staticStatuses {
		got := d.resp(statusSids[i]).headers
		if len(got) != 1 || got[0].name != ":status" || got[0].value != wantStatus {
			panic(fmt.Sprintf("static status mismatch at %d: got %+v, want %s", i, got, wantStatus))
		}
	}
	if d.connErr.code != 0x0105 {
		panic(fmt.Sprintf("expected H3_FRAME_UNEXPECTED (0x105), got 0x%x (%s)", d.connErr.code, d.connErr.msg))
	}
	err := <-srvDone
	var appErr *quic.ApplicationError
	if !errors.As(err, &appErr) || appErr.ErrorCode != 0x0105 {
		panic(fmt.Sprintf("server did not observe 0x105 close: %v", err))
	}
	fmt.Println("wire_compliance_and_duplicate_settings PASS (fragmented QPACK cross-check + static statuses + dup SETTINGS 0x105)")
}

// Scenario 3 & 4: Negative QPACK Huffman corruption (0x200) and field-section limit exceeded (0x107).
func runNegativeWireCase(pion, name string, maxField int, malformedQpack []byte, wantCode uint64) {
	ctx, cancel := context.WithTimeout(context.Background(), 20*time.Second)
	defer cancel()
	cert, pin := newCertificate()
	udp, ln := newQUICListener(cert)
	defer udp.Close()
	defer ln.Close()

	srvDone := make(chan error, 1)
	go func() {
		conn, err := ln.Accept(ctx)
		if err != nil {
			srvDone <- err
			return
		}
		ctrl, err := conn.OpenUniStreamSync(ctx)
		check(err)
		_, err = ctrl.Write(append(quicvarint.Append(nil, 0x00), appendSettingsFrame(false, false)...))
		check(err)
		str, err := conn.AcceptStream(ctx)
		check(err)
		_, err = str.Write(appendH3Frame(0x01, malformedQpack))
		check(err)
		<-conn.Context().Done()
		srvDone <- context.Cause(conn.Context())
	}()

	d, cleanup := startClient(ctx, pion, udp.LocalAddr().(*net.UDPAddr), pin, maxField)
	defer cleanup()
	d.call("REQ", "GET", "/"+name, "-", 1)
	for d.connErr == nil {
		d.step()
	}
	if d.connErr.code != wantCode {
		panic(fmt.Sprintf("%s: expected 0x%x, got 0x%x (%s)", name, wantCode, d.connErr.code, d.connErr.msg))
	}
	<-srvDone
	fmt.Printf("%s PASS (rejected with 0x%x)\n", name, wantCode)
}

func runQpackStatic99Check(pion string) {
	ctx, cancel := context.WithTimeout(context.Background(), 15*time.Second)
	defer cancel()
	cmd := exec.CommandContext(ctx, pion)
	stdin, err := cmd.StdinPipe()
	check(err)
	stdout, err := cmd.StdoutPipe()
	check(err)
	cmd.Stderr = os.Stderr
	check(cmd.Start())
	defer cmd.Process.Kill()
	rd := bufio.NewReader(stdout)
	qdec := qpack.NewDecoder(nil)

	for idx := 0; idx < 99; idx++ {
		var wire []byte
		wire = append(wire, 0x00, 0x00)
		if idx < 63 {
			wire = append(wire, byte(0xc0|idx))
		} else {
			wire = append(wire, 0xff, byte(idx-63))
		}
		goFields, err := qdec.DecodeFull(wire)
		check(err)
		if len(goFields) != 1 {
			panic(fmt.Sprintf("quic-go/qpack decoded %d fields at idx %d", len(goFields), idx))
		}
		_, err = fmt.Fprintf(stdin, "QPACK_DECODE 0 %s\n", hex.EncodeToString(wire))
		check(err)
		var got []headerKV
		for {
			line, err := rd.ReadString('\n')
			check(err)
			line = strings.TrimRight(line, "\r\n")
			if line == "END" {
				break
			}
			parts := strings.SplitN(line, " ", 3)
			if parts[0] == "QHDR" {
				got = append(got, headerKV{name: unhexStr(parts[1]), value: unhexStr(parts[2])})
			} else if parts[0] == "ERROR" {
				panic(fmt.Sprintf("pion QPACK decode failed at idx %d: %s", idx, line))
			}
		}
		if len(got) != 1 || got[0].name != goFields[0].Name || got[0].value != goFields[0].Value {
			panic(fmt.Sprintf("QPACK static[%d] mismatch: pion=%+v vs quic-go=%+v", idx, got, goFields[0]))
		}
	}
	_ = stdin.Close()
	_ = cmd.Wait()
	fmt.Println("qpack_static_99 PASS (all 99 RFC 9204 static entries verified against quic-go/qpack v0.5.1)")
}

func main() {
	pion := flag.String("pion", "", "path to Pion HTTP/3 interop driver")
	flag.Parse()
	if *pion == "" {
		flag.Usage()
		os.Exit(2)
	}
	// Avoid unused import check on encoding/binary if not used directly.
	_ = binary.BigEndian

	runHTTP3ServerInterop(*pion)
	runWireComplianceAndDuplicateSettings(*pion)
	runQpackStatic99Check(*pion)

	// Bad Huffman padding: field section prefix (00 00) + static ":status 200" (0xd9) + literal name "a" (0x21 'a') + Huffman len=1, 0xff (invalid non-EOS padding) (0x81 0xff).
	runNegativeWireCase(*pion, "qpack_bad_huffman", 65536, []byte{0x00, 0x00, 0xd9, 0x21, 'a', 0x81, 0xff}, 0x0200)

	// Field section length limit: Pion max_field_section_size=48, server sends QPACK literal exceeding limit.
	var bigBlock bytes.Buffer
	enc := qpack.NewEncoder(&bigBlock)
	check(enc.WriteField(qpack.HeaderField{Name: ":status", Value: "200"}))
	check(enc.WriteField(qpack.HeaderField{Name: "x-big", Value: strings.Repeat("v", 80)}))
	check(enc.Close())
	runNegativeWireCase(*pion, "qpack_field_limit", 48, bigBlock.Bytes(), 0x0107)
}
