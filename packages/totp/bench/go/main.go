package main

import (
	"crypto/hmac"
	"crypto/sha256"
	"encoding/binary"
	"fmt"
)

func totpSha256(secret []byte, ts int64) int64 {
	var buf [8]byte
	binary.BigEndian.PutUint64(buf[:], uint64(ts/30))
	mac := hmac.New(sha256.New, secret)
	mac.Write(buf[:])
	sum := mac.Sum(nil)
	off := sum[len(sum)-1] & 0x0f
	bin := (int64(sum[off]&0x7f) << 24) |
		(int64(sum[off+1]) << 16) |
		(int64(sum[off+2]) << 8) |
		int64(sum[off+3])
	return bin % 100000000
}

func main() {
	secret := []byte("12345678901234567890123456789012")
	var acc int64
	for i := 0; i < 20000; i++ {
		ts := int64(1700000000) + int64(i*30)
		acc ^= totpSha256(secret, ts)
	}
	fmt.Printf("acc=%d\n", acc)
}
