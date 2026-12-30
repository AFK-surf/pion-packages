// Go counterpart of bench/pion: strings.ToLower / Fields / Lines / SplitN.
package main

import (
	"fmt"
	"os"
	"strconv"
	"strings"
)

func lines(s string) []string {
	out := []string{}
	for l := range strings.Lines(s) {
		l = strings.TrimSuffix(l, "\n")
		l = strings.TrimSuffix(l, "\r")
		out = append(out, l)
	}
	return out
}

func main() {
	work := os.Args[1]
	data, err := os.ReadFile(os.Args[2])
	if err != nil {
		panic(err)
	}
	iters, _ := strconv.Atoi(os.Args[3])
	text := string(data)
	rows := lines(text)
	var count, bytes int64
	for it := 0; it < iters; it++ {
		switch work {
		case "to_lower":
			for _, r := range rows {
				l := strings.ToLower(r)
				count++
				bytes += int64(len(l))
			}
		case "fields":
			for _, r := range rows {
				for _, f := range strings.Fields(r) {
					count++
					bytes += int64(len(f))
				}
			}
		case "lines":
			for _, l := range lines(text) {
				count++
				bytes += int64(len(l))
			}
		case "split_n":
			for _, r := range rows {
				for _, p := range strings.SplitN(r, " ", 4) {
					count++
					bytes += int64(len(p))
				}
			}
		default:
			panic("unknown workload")
		}
	}
	fmt.Printf("%s count=%d bytes=%d\n", work, count, bytes)
}
