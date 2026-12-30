package main

import (
	"fmt"

	"golang.org/x/net/publicsuffix"
)

func main() {
	hosts := []string{
		"www.example.com",
		"a.b.example.co.uk",
		"www.city.kobe.jp",
		"b.c.kobe.jp",
		"alice.github.io",
		"app.herokuapp.com",
		"www.test.k12.ak.us",
		"b.test.ck",
		"www.ck",
		"sub.domain.org",
	}
	var total int64
	for r := 0; r < 2000; r++ {
		for _, h := range hosts {
			if d, err := publicsuffix.EffectiveTLDPlusOne(h); err == nil {
				total += int64(len(d))
			}
		}
	}
	fmt.Printf("total=%d\n", total)
}
