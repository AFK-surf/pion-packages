// Loopback reference peer for the post-quantum Pion client.
package main

import (
	"context"
	"crypto/tls"
	"crypto/x509"
	"flag"
	"fmt"
	"io"
	"net"
	"os"
	"time"

	"github.com/quic-go/quic-go"
	"github.com/quic-go/quic-go/qlogwriter"
)

func run() error {
	certPath := flag.String("cert", "", "server certificate PEM")
	keyPath := flag.String("key", "", "seed-only ML-DSA-87 key PEM")
	clientCA := flag.String("client-ca", "", "require a client certificate from this CA PEM")
	group := flag.Uint("group", uint(tls.MLKEM1024), "TLS named group")
	retry := flag.Bool("retry", false, "validate client address with Retry")
	flag.Parse()

	cert, err := tls.LoadX509KeyPair(*certPath, *keyPath)
	if err != nil {
		return err
	}
	packetConn, err := net.ListenUDP("udp4", &net.UDPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if err != nil {
		return err
	}
	defer packetConn.Close()
	transport := &quic.Transport{
		Conn:                packetConn,
		VerifySourceAddress: func(net.Addr) bool { return *retry },
	}
	defer transport.Close()
	tlsConfig := &tls.Config{
		MinVersion:             tls.VersionTLS13,
		Certificates:           []tls.Certificate{cert},
		NextProtos:             []string{"pion-quic-test"},
		CurvePreferences:       []tls.CurveID{tls.CurveID(*group)},
		SessionTicketsDisabled: true,
	}
	if *clientCA != "" {
		pem, err := os.ReadFile(*clientCA)
		if err != nil {
			return err
		}
		tlsConfig.ClientCAs = x509.NewCertPool()
		if !tlsConfig.ClientCAs.AppendCertsFromPEM(pem) {
			return fmt.Errorf("invalid client CA")
		}
		tlsConfig.ClientAuth = tls.RequireAndVerifyClientCert
	}
	trace := &cryptoTrace{}
	listener, err := transport.Listen(tlsConfig, &quic.Config{
		InitialPacketSize: 1200, DisablePathMTUDiscovery: true,
		Tracer: func(context.Context, bool, quic.ConnectionID) qlogwriter.Trace { return trace },
	})
	if err != nil {
		return err
	}
	defer listener.Close()
	fmt.Println(packetConn.LocalAddr().(*net.UDPAddr).Port)
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	conn, err := listener.Accept(ctx)
	if err != nil {
		return err
	}
	state := conn.ConnectionState().TLS
	if state.CipherSuite != tls.TLS_AES_256_GCM_SHA384 || state.CurveID != tls.CurveID(*group) {
		return fmt.Errorf("unexpected negotiated suite %#04x, group %#04x", state.CipherSuite, state.CurveID)
	}
	stream, err := conn.AcceptStream(ctx)
	if err != nil {
		return err
	}
	if _, err := io.Copy(stream, stream); err != nil {
		return err
	}
	if err := stream.Close(); err != nil {
		return err
	}
	fmt.Printf("group=%#04x suite=%#04x leaf=%d bytes retry=%t verified_client_chains=%d\n",
		uint16(state.CurveID), state.CipherSuite, len(cert.Certificate[0]), *retry, len(state.VerifiedChains))
	trace.mu.Lock()
	in, out, hs := trace.clientInitial, trace.serverInitial, trace.serverHandshake
	fmt.Printf("CRYPTO client_initial=%dB/%d server_initial=%dB/%d server_handshake=%dB/%d\n",
		in.end, len(in.offsets), out.end, len(out.offsets), hs.end, len(hs.offsets))
	enough := len(in.offsets) >= 2 && len(out.offsets) >= 2 && hs.end > int64(len(cert.Certificate[0])) && len(hs.offsets) >= 7
	trace.mu.Unlock()
	if !enough {
		return fmt.Errorf("expected fragmented CRYPTO at both levels")
	}
	<-conn.Context().Done()
	return nil
}

func main() {
	if err := run(); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
