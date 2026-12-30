package main

import (
	"encoding/binary"
	"fmt"

	"golang.org/x/crypto/chacha20poly1305"
)

func main() {
	const body = 1200
	aead, err := chacha20poly1305.New(make([]byte, 32))
	if err != nil {
		panic(err)
	}
	buf := make([]byte, 16+body+16)
	for i := 0; i < body; i++ {
		buf[16+i] = byte(i)
	}
	var nonce [12]byte
	sum := uint32(2166136261)
	for seq := uint64(0); seq < 60000; seq++ {
		binary.LittleEndian.PutUint32(buf, 4)
		binary.LittleEndian.PutUint32(buf[4:], 128)
		binary.LittleEndian.PutUint64(buf[8:], seq)
		binary.LittleEndian.PutUint64(nonce[4:], seq)
		packet := aead.Seal(buf[:16], nonce[:], buf[16:16+body], nil)
		for _, b := range packet[16+body:] {
			sum = (sum ^ uint32(b)) * 16777619
		}
		plaintext, err := aead.Open(packet[16:16], nonce[:], packet[16:], nil)
		if err != nil || len(plaintext) != body || plaintext[body-1] != 175 {
			panic("transport roundtrip")
		}
	}
	fmt.Println(sum)
}
