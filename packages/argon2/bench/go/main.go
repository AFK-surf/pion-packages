package main

import (
	"encoding/hex"
	"fmt"
	"os"

	"golang.org/x/crypto/argon2"
)

func main() {
	var lanes uint8 = 1
	if len(os.Args) >= 2 && os.Args[1] == "p4" {
		lanes = 4
	}
	salt := []byte("pion-argon2-bench-salt-01234567")
	for i := 0; i < 4; i++ {
		pw := fmt.Sprintf("password-%d", i)
		tag := argon2.IDKey([]byte(pw), salt, 2, 16384, lanes, 32)
		fmt.Println(hex.EncodeToString(tag))
	}
}
