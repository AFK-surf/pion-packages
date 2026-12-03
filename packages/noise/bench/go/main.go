package main

import (
	"bytes"
	"fmt"

	"github.com/flynn/noise"
)

func must[T any](value T, err error) T {
	if err != nil {
		panic(err)
	}
	return value
}

func seed(n byte) []byte {
	key := make([]byte, 32)
	key[8] = n
	return key
}

func main() {
	initKey := must(noise.DH25519.GenerateKeypair(bytes.NewReader(seed(1))))
	respKey := must(noise.DH25519.GenerateKeypair(bytes.NewReader(seed(2))))
	cs := noise.NewCipherSuite(noise.DH25519, noise.CipherChaChaPoly, noise.HashBLAKE2s)
	prologue := []byte("noise benchmark")
	payload := []byte("early payload")
	sum := uint32(2166136261)
	for i := 0; i < 1000; i++ {
		a := noise.Config{CipherSuite: cs, Random: bytes.NewReader(seed(33)), Pattern: noise.HandshakeIK,
			Initiator: true, Prologue: prologue, StaticKeypair: initKey, PeerStatic: respKey.Public}
		b := noise.Config{CipherSuite: cs, Random: bytes.NewReader(seed(34)), Pattern: noise.HandshakeIK,
			Prologue: prologue, StaticKeypair: respKey}
		if i%2 != 0 {
			a.PresharedKeyPlacement, b.PresharedKeyPlacement = 2, 2
			a.PresharedKey, b.PresharedKey = seed(3), seed(3)
		}
		init := must(noise.NewHandshakeState(a))
		resp := must(noise.NewHandshakeState(b))
		one, _, _, err := init.WriteMessage(nil, payload)
		if err != nil {
			panic(err)
		}
		got, _, _, err := resp.ReadMessage(nil, one)
		if err != nil || !bytes.Equal(got, payload) {
			panic("initiator payload")
		}
		two, _, _, err := resp.WriteMessage(nil, payload)
		if err != nil {
			panic(err)
		}
		got, _, _, err = init.ReadMessage(nil, two)
		if err != nil || !bytes.Equal(got, payload) {
			panic("responder payload")
		}
		for _, message := range [][]byte{one, two, init.ChannelBinding()} {
			for _, b := range message {
				sum = (sum ^ uint32(b)) * 16777619
			}
		}
	}
	fmt.Println(sum)
}
