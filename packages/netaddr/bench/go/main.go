package main

import (
	"fmt"
	"net/netip"
)

func main() {
	inputs := []string{"192.0.2.129/24", "198.51.100.237/28", "203.0.113.2/32", "0.0.0.0/0", "2001:db8:ffff::ac/48", "2001:db8:1:2:ffff::ef/65", "::ffff:192.0.2.129/120", "::/0"}
	sum := uint32(2166136261)
	for i := 0; i < 400000; i++ {
		normalized := netip.MustParsePrefix(inputs[i%len(inputs)]).Masked().String()
		for j := range normalized {
			sum = (sum ^ uint32(normalized[j])) * 16777619
		}
	}
	fmt.Println(sum)
}
