package main

import (
	"crypto/aes"
	"crypto/cipher"
	"crypto/hmac"
	"crypto/md5"
	"crypto/sha1"
	"encoding/binary"
	"fmt"
	"os"
	"strconv"
)

func evpBytesToKey(pw []byte, keyLen int) []byte {
	var d, prev []byte
	for len(d) < keyLen {
		h := md5.New()
		h.Write(prev)
		h.Write(pw)
		prev = h.Sum(nil)
		d = append(d, prev...)
	}
	return d[:keyLen]
}

func hkdfSha1(ikm, salt, info []byte, outLen int) []byte {
	prkMac := hmac.New(sha1.New, salt)
	prkMac.Write(ikm)
	prk := prkMac.Sum(nil)
	var okm, t []byte
	for c := byte(1); len(okm) < outLen; c++ {
		m := hmac.New(sha1.New, prk)
		m.Write(t)
		m.Write(info)
		m.Write([]byte{c})
		t = m.Sum(nil)
		okm = append(okm, t...)
	}
	return okm[:outLen]
}

func fnv1aUpdate(h uint64, data []byte) uint64 {
	for _, b := range data {
		h = (h ^ uint64(b)) * 1099511628211
	}
	return h
}

func incNonce(n *[12]byte) {
	for i := 0; i < 12; i++ {
		n[i]++
		if n[i] != 0 {
			break
		}
	}
}

func encodeDomainAddr(host string, port int) []byte {
	out := make([]byte, 4+len(host))
	out[0] = 0x03
	out[1] = byte(len(host))
	copy(out[2:], host)
	binary.BigEndian.PutUint16(out[2+len(host):], uint16(port))
	return out
}

func benchStream(mib int) int {
	totalBytes := mib * 1048576
	chunkSize := 16383
	mk := evpBytesToKey([]byte("bench-stream-password"), 16)
	txSalt := make([]byte, 16)
	for i := range txSalt {
		txSalt[i] = byte(i + 1)
	}
	subkeyW := hkdfSha1(mk, txSalt, []byte("ss-subkey"), 16)
	blkW, _ := aes.NewCipher(subkeyW)
	aeadW, _ := cipher.NewGCM(blkW)

	payload := make([]byte, chunkSize)
	for i := range payload {
		payload[i] = byte((i*31 + 7) & 0xFF)
	}
	addr := encodeDomainAddr("bench.example.com", 443)

	var aeadR cipher.AEAD
	var nW, nR [12]byte
	var h uint64 = 14695981039346656037
	sent := 0
	wireBytes := 0
	first := true
	for sent < totalBytes {
		rem := totalBytes - sent
		n := chunkSize
		if first {
			n = chunkSize - len(addr)
		}
		if rem < n {
			n = rem
		}
		var wire []byte
		if first {
			first = false
			pt := make([]byte, len(addr)+n)
			copy(pt, addr)
			copy(pt[len(addr):], payload[:n])
			var lenBuf [2]byte
			binary.BigEndian.PutUint16(lenBuf[:], uint16(len(pt)))
			wire = make([]byte, 0, len(txSalt)+18+len(pt)+16)
			wire = append(wire, txSalt...)
			wire = aeadW.Seal(wire, nW[:], lenBuf[:], nil)
			incNonce(&nW)
			wire = aeadW.Seal(wire, nW[:], pt, nil)
			incNonce(&nW)
		} else {
			var lenBuf [2]byte
			binary.BigEndian.PutUint16(lenBuf[:], uint16(n))
			wire = make([]byte, 0, 18+n+16)
			wire = aeadW.Seal(wire, nW[:], lenBuf[:], nil)
			incNonce(&nW)
			wire = aeadW.Seal(wire, nW[:], payload[:n], nil)
			incNonce(&nW)
		}
		wireBytes += len(wire)

		pos := 0
		if aeadR == nil {
			rxSalt := wire[:16]
			pos = 16
			subkeyR := hkdfSha1(mk, rxSalt, []byte("ss-subkey"), 16)
			blkR, _ := aes.NewCipher(subkeyR)
			aeadR, _ = cipher.NewGCM(blkR)
		}
		lenPt, err := aeadR.Open(nil, nR[:], wire[pos:pos+18], nil)
		if err != nil {
			return 1
		}
		incNonce(&nR)
		pos += 18
		clen := int(binary.BigEndian.Uint16(lenPt))
		dec, err := aeadR.Open(nil, nR[:], wire[pos:pos+clen+16], nil)
		if err != nil {
			return 2
		}
		incNonce(&nR)
		if len(dec) > n {
			// Skip target addr prefix on first packet
			dlen := int(dec[1])
			dec = dec[4+dlen:]
		}
		h = fnv1aUpdate(h, dec)
		sent += n
	}
	fmt.Printf("stream bytes=%d wire=%d hash=%d\n", sent, wireBytes, h)
	return 0
}

func benchUDP(ops int) int {
	mk := evpBytesToKey([]byte("bench-udp-password"), 32)
	addr := encodeDomainAddr("dns.example.org", 53)
	payload := make([]byte, 512)
	for i := range payload {
		payload[i] = byte((i*17 + 3) & 0xFF)
	}
	salt := make([]byte, 32)
	var zeroNonce [12]byte
	var replay [128][32]byte
	replayCount := 0
	replayHead := 0
	var h uint64 = 14695981039346656037
	ptBuf := make([]byte, len(addr)+len(payload))
	copy(ptBuf, addr)
	copy(ptBuf[len(addr):], payload)

	for i := 0; i < ops; i++ {
		salt[0] = byte(i & 0xFF)
		salt[1] = byte((i >> 8) & 0xFF)
		salt[2] = byte((i >> 16) & 0xFF)
		salt[3] = byte((i >> 24) & 0xFF)
		subW := hkdfSha1(mk, salt, []byte("ss-subkey"), 32)
		blkW, _ := aes.NewCipher(subW)
		aeadW, _ := cipher.NewGCM(blkW)
		pkt := make([]byte, 32, 32+len(ptBuf)+16)
		copy(pkt, salt)
		pkt = aeadW.Seal(pkt, zeroNonce[:], ptBuf, nil)

		rxSalt := pkt[:32]
		for s := 0; s < replayCount; s++ {
			if string(replay[s][:]) == string(rxSalt) {
				return 1
			}
		}
		subR := hkdfSha1(mk, rxSalt, []byte("ss-subkey"), 32)
		blkR, _ := aes.NewCipher(subR)
		aeadR, _ := cipher.NewGCM(blkR)
		plain, err := aeadR.Open(nil, zeroNonce[:], pkt[32:], nil)
		if err != nil {
			return 2
		}
		if replayCount < 128 {
			copy(replay[replayCount][:], rxSalt)
			replayCount++
		} else {
			copy(replay[replayHead][:], rxSalt)
			replayHead = (replayHead + 1) % 128
		}
		dlen := int(plain[1])
		port := int(binary.BigEndian.Uint16(plain[2+dlen : 4+dlen]))
		out := plain[4+dlen:]
		h = fnv1aUpdate(h, out) ^ uint64(port)
	}
	fmt.Printf("udp ops=%d hash=%d\n", ops, h)
	return 0
}

func main() {
	mode := "stream"
	if len(os.Args) > 1 {
		mode = os.Args[1]
	}
	switch mode {
	case "stream":
		mib := 16
		if len(os.Args) > 2 {
			if v, err := strconv.Atoi(os.Args[2]); err == nil && v > 0 {
				mib = v
			}
		}
		os.Exit(benchStream(mib))
	case "udp":
		ops := 5000
		if len(os.Args) > 2 {
			if v, err := strconv.Atoi(os.Args[2]); err == nil && v > 0 {
				ops = v
			}
		}
		os.Exit(benchUDP(ops))
	default:
		os.Exit(1)
	}
}
