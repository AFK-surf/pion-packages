// Go counterpart of bench/pion: sorted entries via slices.Sorted(maps.Keys),
// word counting with map lookups.
package main

import (
	"fmt"
	"maps"
	"os"
	"slices"
	"strconv"
)

func lcg(x int64) int64 { return (x*1103515245 + 12345) & 0x7FFFFFFF }

func main() {
	work := os.Args[1]
	n, _ := strconv.Atoi(os.Args[2])
	iters, _ := strconv.Atoi(os.Args[3])
	seed := int64(1)
	var check int64
	for it := 0; it < iters; it++ {
		switch work {
		case "entries":
			m := map[string]int32{}
			for i := 0; i < n; i++ {
				seed = lcg(seed)
				m["k"+strconv.FormatInt(seed, 10)] = int32(i)
			}
			keys := slices.Sorted(maps.Keys(m))
			type kv struct {
				k string
				v int32
			}
			es := make([]kv, 0, len(keys))
			for _, k := range keys {
				es = append(es, kv{k, m[k]})
			}
			for i := 0; i < len(es); i += 101 {
				check += int64(es[i].v%13) * int64(i)
			}
		case "count":
			m := map[string]int32{}
			for i := 0; i < n; i++ {
				seed = lcg(seed)
				m["w"+strconv.FormatInt(seed%5000, 10)]++
			}
			check += int64(len(m)) + int64(m["w42"])
		default:
			panic("unknown workload")
		}
	}
	fmt.Printf("%s check=%d\n", work, check)
}
