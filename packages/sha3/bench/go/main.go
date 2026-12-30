package main

import (
	"crypto/sha3"
	"fmt"
)

// 32 SHA3-256 digests of a 1 MiB buffer (first byte varied) plus a 1 MiB SHAKE256 squeeze.
func main() {
	n := 1048576
	data := make([]byte, n)
	for j := range data {
		data[j] = byte(j*31 + 7)
	}
	sum := uint32(2166136261)
	for r := 0; r < 32; r++ {
		data[0] = byte(r)
		h := sha3.Sum256(data)
		for _, b := range h {
			sum = (sum ^ uint32(b)) * 16777619
		}
	}
	x := sha3.SumSHAKE256(data, n)
	for _, b := range x {
		sum = (sum ^ uint32(b)) * 16777619
	}
	fmt.Println(sum)
}
