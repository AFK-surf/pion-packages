package main

import (
	"bytes"
	"crypto/aes"
	"crypto/cipher"
	"crypto/sha256"
	"encoding/binary"
	"fmt"
	"os"
	"strconv"
)

func patternedBytes(n, seed int) []byte {
	out := make([]byte, n)
	for i := range out {
		out[i] = byte(i*37 + seed)
	}
	return out
}

func main() {
	if len(os.Args) != 3 {
		os.Exit(2)
	}
	bits, err := strconv.Atoi(os.Args[1])
	if err != nil || (bits != 128 && bits != 256) {
		os.Exit(2)
	}
	payload, err := strconv.Atoi(os.Args[2])
	if err != nil || (payload != 64 && payload != 1350 && payload != 16384) {
		os.Exit(2)
	}
	block, err := aes.NewCipher(patternedBytes(bits/8, 17))
	if err != nil {
		panic(err)
	}
	gcm, err := cipher.NewGCM(block)
	if err != nil {
		panic(err)
	}

	var nonce [12]byte
	aad := patternedBytes(31, 29)
	plaintext := patternedBytes(payload, 91)
	buf := make([]byte, payload+gcm.Overhead())
	copy(buf, plaintext)
	var digest uint32
	for i := 0; i < 16777216/payload; i++ {
		binary.BigEndian.PutUint32(nonce[8:], uint32(i))
		buf = gcm.Seal(buf[:0], nonce[:], buf[:payload], aad)
		digest = (digest ^ uint32(buf[payload+i%16])) * 16777619
		opened, err := gcm.Open(buf[:0], nonce[:], buf, aad)
		if err != nil || len(opened) != payload {
			panic("AES-GCM round trip failed")
		}
	}
	if !bytes.Equal(buf[:payload], plaintext) {
		panic("AES-GCM plaintext changed")
	}
	fmt.Printf("%d %x\n", digest, sha256.Sum256(buf))
}
