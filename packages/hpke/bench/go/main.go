// The same workload as ../pion with crypto/hpke. Go draws its own ephemeral
// keys, so the output covers only what does not depend on them: the plaintext
// the recipient opened. Both programs also check that the exporters agree.
package main

import (
	"bytes"
	"crypto/ecdh"
	"crypto/hpke"
	"crypto/sha256"
	"fmt"
	"os"
)

func must[T any](v T, err error) T {
	if err != nil {
		panic(err)
	}
	return v
}

func main() {
	rounds, messages, size := 300, 1, 512
	if len(os.Args) > 1 && os.Args[1] == "bulk" {
		rounds, messages, size = 1, 2048, 16384
	}
	raw := make([]byte, 32)
	for i := range raw {
		raw[i] = byte(i*7 + 1)
	}
	sk := must(hpke.NewDHKEMPrivateKey(must(ecdh.X25519().NewPrivateKey(raw))))
	info := []byte("hpke benchmark")
	plaintext := make([]byte, size)
	for i := range plaintext {
		plaintext[i] = byte(i*31 + 7)
	}
	digest := sha256.New()
	for range rounds {
		enc, tx, err := hpke.NewSender(sk.PublicKey(), hpke.HKDFSHA256(), hpke.AES128GCM(), info)
		if err != nil {
			panic(err)
		}
		rx := must(hpke.NewRecipient(enc, sk, hpke.HKDFSHA256(), hpke.AES128GCM(), info))
		for m := range messages {
			plaintext[0] = byte(m)
			digest.Write(must(rx.Open(enc, must(tx.Seal(enc, plaintext)))))
		}
		if !bytes.Equal(must(tx.Export(string(info), 32)), must(rx.Export(string(info), 32))) {
			panic("exporters differ")
		}
	}
	fmt.Printf("%x\n", digest.Sum(nil))
}
