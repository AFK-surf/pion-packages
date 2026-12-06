package main

import (
	"crypto/mlkem"
	"fmt"
)

// 1,000 rounds of ML-KEM-1024 KeyGen(d || z) followed by Decaps of a fixed-pattern ciphertext
// (implicit-rejection path: full decrypt, re-encrypt and constant-time select).
func main() {
	seed := make([]byte, 64)
	ct := make([]byte, 1568)
	sum := uint32(2166136261)
	for i := 0; i < 1000; i++ {
		for j := range seed {
			seed[j] = byte(j*13 + i*7)
		}
		for j := range ct {
			ct[j] = byte(j*31 + i*17 + 5)
		}
		dk, err := mlkem.NewDecapsulationKey1024(seed)
		if err != nil {
			panic(err)
		}
		k, err := dk.Decapsulate(ct)
		if err != nil {
			panic(err)
		}
		for _, b := range dk.EncapsulationKey().Bytes() {
			sum = (sum ^ uint32(b)) * 16777619
		}
		for _, b := range k {
			sum = (sum ^ uint32(b)) * 16777619
		}
	}
	fmt.Println(sum)
}
