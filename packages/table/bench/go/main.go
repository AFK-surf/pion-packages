// table head-to-head: text/tabwriter (minwidth 0, padding 3, ' ').
package main

import (
	"bytes"
	"fmt"
	"os"
	"strconv"
	"strings"
	"text/tabwriter"
)

func main() {
	iters, _ := strconv.Atoi(os.Args[3])
	data, _ := os.ReadFile(os.Args[2])
	var rows [][]string
	for _, l := range strings.Split(string(data), "\n") {
		if l != "" {
			rows = append(rows, strings.Split(l, "\t"))
		}
	}
	var total uint64
	h := uint64(14695981039346656037)
	for it := 0; it < iters; it++ {
		var b bytes.Buffer
		w := tabwriter.NewWriter(&b, 0, 8, 3, ' ', 0)
		for _, r := range rows {
			w.Write([]byte(strings.Join(r, "\t") + "\n"))
		}
		w.Flush()
		out := b.Bytes()
		total += uint64(len(out))
		if it == 0 {
			for _, c := range out {
				h = (h ^ uint64(c)) * 1099511628211
			}
		}
	}
	fmt.Printf("align bytes=%d fnv=%d\n", total, h)
}
