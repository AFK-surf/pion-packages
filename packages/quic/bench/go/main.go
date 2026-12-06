// Head-to-head reference for packages/quic/bench/pion: quic-go's public
// quicvarint codec and the Go standard library AES-128-GCM / AES-ECB
// primitives that quic-go's packet sealer uses (RFC 9001 §5.3–§5.4).
package main

import (
	"crypto/aes"
	"crypto/cipher"
	"crypto/hkdf"
	"crypto/sha256"
	"encoding/binary"
	"fmt"
	"os"
	"strconv"

	"github.com/quic-go/quic-go/quicvarint"
)

func nextState(s uint64) uint64 { return s*6364136223846793005 + 1442695040888963407 }

func varintValue(s uint64) uint64 {
	r := s >> 2
	switch (s >> 60) & 3 {
	case 0:
		return r & 63
	case 1:
		return r & 16383
	case 2:
		return r & 1073741823
	default:
		return r & 4611686018427387903
	}
}

func benchVarint(n int) {
	buf := make([]byte, 0, 8*n)
	s := uint64(1)
	for i := 0; i < n; i++ {
		s = nextState(s)
		buf = quicvarint.Append(buf, varintValue(s))
	}
	var sum, fold uint64
	b := buf
	for i := 0; i < n; i++ {
		v, l, err := quicvarint.Parse(b)
		if err != nil {
			os.Exit(2)
		}
		sum += v
		fold = (fold ^ v) * 1099511628211
		b = b[l:]
	}
	fmt.Printf("varint n=%d bytes=%d sum=%d fold=%d\n", n, len(buf), sum, fold)
}

func expandLabel(secret []byte, label string, length int) []byte {
	full := "tls13 " + label
	info := make([]byte, 0, 4+len(full))
	info = binary.BigEndian.AppendUint16(info, uint16(length))
	info = append(info, byte(len(full)))
	info = append(info, full...)
	info = append(info, 0)
	out, err := hkdf.Expand(sha256.New, secret, string(info), length)
	if err != nil {
		panic(err)
	}
	return out
}

type keys struct {
	aead cipher.AEAD
	iv   []byte
	hp   cipher.Block
}

func (k *keys) nonce(pn uint64, out []byte) {
	copy(out, k.iv)
	for i := 0; i < 8; i++ {
		out[11-i] ^= byte(pn >> (8 * i))
	}
}

func benchPackets(n int) {
	dcid := []byte{0x83, 0x94, 0xc8, 0xf0, 0x3e, 0x51, 0x57, 0x08}
	salt := []byte{0x38, 0x76, 0x2c, 0xf7, 0xf5, 0x59, 0x34, 0xb3, 0x4d, 0x17,
		0x9a, 0xe6, 0xa4, 0xc8, 0x0c, 0xad, 0xcc, 0xbb, 0x7f, 0x0a}
	initial, err := hkdf.Extract(sha256.New, dcid, salt)
	if err != nil {
		panic(err)
	}
	client := expandLabel(initial, "client in", 32)
	block, err := aes.NewCipher(expandLabel(client, "quic key", 16))
	if err != nil {
		panic(err)
	}
	aead, err := cipher.NewGCM(block)
	if err != nil {
		panic(err)
	}
	hp, err := aes.NewCipher(expandLabel(client, "quic hp", 16))
	if err != nil {
		panic(err)
	}
	k := &keys{aead: aead, iv: expandLabel(client, "quic iv", 12), hp: hp}

	const body = 1162
	payload := make([]byte, body)
	for i := range payload {
		payload[i] = byte(i*7 + 3)
	}
	header := make([]byte, 13)
	header[0] = 0x43
	copy(header[1:], dcid)
	nonce := make([]byte, 12)
	mask := make([]byte, 16)
	fold := uint64(14695981039346656037)
	largest := int64(-1)
	for i := 0; i < n; i++ {
		pn := uint64(i)
		binary.BigEndian.PutUint32(header[9:], uint32(pn))
		payload[0] = byte(i)
		// Seal: AEAD over the payload with the header as associated data.
		k.nonce(pn, nonce)
		packet := make([]byte, 13, 13+body+16)
		copy(packet, header)
		packet = k.aead.Seal(packet, nonce, payload, header)
		// Header protection: sample 4 bytes after the packet number start.
		k.hp.Encrypt(mask, packet[9+4:9+4+16])
		packet[0] ^= mask[0] & 0x1f
		for j := 0; j < 4; j++ {
			packet[9+j] ^= mask[1+j]
		}
		l := len(packet)
		for j := 0; j < 16; j++ {
			fold = (fold ^ uint64(packet[j])) * 1099511628211
			fold = (fold ^ uint64(packet[l-16+j])) * 1099511628211
		}
		// Open: copy like the receive path, remove header protection, decode, authenticate.
		recv := append([]byte(nil), packet...)
		k.hp.Encrypt(mask, recv[9+4:9+4+16])
		recv[0] ^= mask[0] & 0x1f
		if recv[0]&0x18 != 0 {
			os.Exit(8)
		}
		pnLen := int(recv[0]&3) + 1
		var truncated uint64
		for j := 0; j < pnLen; j++ {
			recv[9+j] ^= mask[1+j]
			truncated = truncated<<8 | uint64(recv[9+j])
		}
		got := decodePacketNumber(largest, truncated, uint(pnLen*8))
		k.nonce(got, nonce)
		hdrLen := 9 + pnLen
		opened, err := k.aead.Open(recv[hdrLen:hdrLen], nonce, recv[hdrLen:], recv[:hdrLen])
		if err != nil || got != pn || len(opened) != body || opened[0] != payload[0] {
			os.Exit(6)
		}
		largest = int64(pn)
	}
	fmt.Printf("packets n=%d bytes=%d fold=%d\n", n, n*(13+body+16), fold)
}

// RFC 9000 Appendix A.3.
func decodePacketNumber(largest int64, truncated uint64, bits uint) uint64 {
	expected := uint64(largest + 1)
	win := uint64(1) << bits
	hwin := win / 2
	mask := win - 1
	candidate := (expected &^ mask) | truncated
	if expected >= hwin && candidate <= expected-hwin && candidate < (1<<62)-win {
		return candidate + win
	}
	if candidate > expected+hwin && candidate >= win {
		return candidate - win
	}
	return candidate
}

func main() {
	if len(os.Args) < 3 {
		fmt.Fprintln(os.Stderr, "usage: quic_bench varint|packets N")
		os.Exit(2)
	}
	n, _ := strconv.Atoi(os.Args[2])
	switch os.Args[1] {
	case "varint":
		benchVarint(n)
	case "packets":
		benchPackets(n)
	default:
		os.Exit(2)
	}
}
