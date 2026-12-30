// Head-to-head benchmark for packages/tls13: Go crypto/tls reference.
//
// Same workloads and output as bench/pion_bench: client and server run in one
// process over an in-memory pipe, TLS 1.3, X25519, TLS_AES_128_GCM_SHA256 and
// an Ed25519 leaf that the client pins by SHA-256 (no chain verification).
//
//	go_tls13_bench hs <n>      n full handshakes, each followed by a 4-byte ping
//	go_tls13_bench bulk <mib>  one handshake, then <mib> MiB client -> server
package main

import (
	"bytes"
	"crypto/sha256"
	"crypto/tls"
	"crypto/x509"
	"errors"
	"fmt"
	"io"
	"net"
	"os"
	"strconv"
)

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

// Test-only key of the fixture leaf (packages/tls13/fixtures_test.pion).
const keyPEM = `-----BEGIN PRIVATE KEY-----
MC4CAQAwBQYDK2VwBCIEIDjb+gyNX0qvf3g5Lxn8KjPfvg1u9EnTMj43Xv1dZQvD
-----END PRIVATE KEY-----
`

func configs() (*tls.Config, *tls.Config) {
	pair, err := tls.X509KeyPair([]byte(certPEM), []byte(keyPEM))
	if err != nil {
		panic(err)
	}
	pin := sha256.Sum256(pair.Certificate[0])
	srv := &tls.Config{
		Certificates:           []tls.Certificate{pair},
		MinVersion:             tls.VersionTLS13,
		CurvePreferences:       []tls.CurveID{tls.X25519},
		SessionTicketsDisabled: true,
	}
	cli := &tls.Config{
		ServerName:       "example.com",
		MinVersion:       tls.VersionTLS13,
		CurvePreferences: []tls.CurveID{tls.X25519},
		// Chain verification is replaced by the leaf pin (same policy as pin_sha256).
		InsecureSkipVerify: true,
		VerifyPeerCertificate: func(raw [][]byte, _ [][]*x509.Certificate) error {
			if len(raw) == 0 {
				return errors.New("no certificate")
			}
			h := sha256.Sum256(raw[0])
			if !bytes.Equal(h[:], pin[:]) {
				return errors.New("pin mismatch")
			}
			return nil
		},
	}
	return cli, srv
}

// session runs one handshake; then the client writes block count times and the server
// reads it fully, returning the byte sum of what the server read.
func session(cli, srv *tls.Config, block []byte, count int) (uint64, error) {
	a, b := net.Pipe()
	done := make(chan error, 1)
	var sum uint64
	go func() {
		s := tls.Server(b, srv)
		buf := make([]byte, 32768)
		pos := 0
		left := len(block) * count
		for left > 0 {
			n, err := s.Read(buf)
			// Running checksum (as bench/pion_bench): bytes at stream offsets that are
			// multiples of 1024 plus the length, independent of record boundaries.
			for j := (1024 - pos%1024) % 1024; j < n; j += 1024 {
				sum += uint64(buf[j])
			}
			pos += n
			sum += uint64(n)
			left -= n
			if err != nil {
				done <- err
				return
			}
		}
		// No close_notify: nobody reads the pipe any more.
		done <- nil
	}()
	c := tls.Client(a, cli)
	if err := c.Handshake(); err != nil {
		return 0, err
	}
	for i := 0; i < count; i++ {
		if _, err := c.Write(block); err != nil {
			return 0, err
		}
	}
	err := <-done
	a.Close()
	b.Close()
	if err != nil && err != io.EOF {
		return 0, err
	}
	return sum, nil
}

func main() {
	if len(os.Args) < 3 {
		fmt.Fprintln(os.Stderr, "usage: go_tls13_bench <hs|bulk> <n>")
		os.Exit(1)
	}
	n, _ := strconv.Atoi(os.Args[2])
	cli, srv := configs()
	switch os.Args[1] {
	case "hs":
		var total uint64
		for i := 0; i < n; i++ {
			s, err := session(cli, srv, []byte("ping"), 1)
			if err != nil {
				panic(err)
			}
			total += s
		}
		fmt.Printf("handshakes=%d ping_sum=%d\n", n, total)
	case "bulk":
		block := make([]byte, 16384)
		for i := range block {
			block[i] = byte(i*31 + 7)
		}
		s, err := session(cli, srv, block, n*64)
		if err != nil {
			panic(err)
		}
		fmt.Printf("bytes=%d sum=%d\n", n<<20, s)
	default:
		os.Exit(1)
	}
}
