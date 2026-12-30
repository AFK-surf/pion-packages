// Go counterpart of bench/pion: slices.SortStableFunc / loop map+filter /
// slices.Compact / slices.BinarySearch.
package main

import (
	"fmt"
	"os"
	"slices"
	"strconv"
)

func lcg(x int64) int64 { return (x*1103515245 + 12345) & 0x7FFFFFFF }

type rec struct{ key, idx int32 }

func main() {
	work := os.Args[1]
	n, _ := strconv.Atoi(os.Args[2])
	iters, _ := strconv.Atoi(os.Args[3])
	seed := int64(1)
	var check int64
	for it := 0; it < iters; it++ {
		switch work {
		case "sort_by":
			recs := []rec{}
			for i := 0; i < n; i++ {
				seed = lcg(seed)
				recs = append(recs, rec{int32(seed % 1000000), int32(i)})
			}
			slices.SortStableFunc(recs, func(a, b rec) int { return int(a.key - b.key) })
			for i := 0; i < n; i += 997 {
				check += int64(recs[i].idx%13) * int64(i)
			}
		case "map_filter":
			xs := []int32{}
			for i := 0; i < n; i++ {
				xs = append(xs, int32(i+it))
			}
			mapped := make([]int32, 0, len(xs))
			for _, x := range xs {
				mapped = append(mapped, x*3+1)
			}
			ys := []int32{}
			for _, x := range mapped {
				if x%2 == 0 {
					ys = append(ys, x)
				}
			}
			var s int64
			for _, y := range ys {
				s += int64(y)
			}
			check += s + int64(len(ys))
		case "dedup":
			xs := []int32{}
			v := int32(0)
			for i := 0; i < n; i++ {
				seed = lcg(seed)
				v += int32(seed % 3)
				xs = append(xs, v)
			}
			xs = slices.Compact(xs)
			check += int64(len(xs)) + int64(xs[len(xs)-1])
		case "binary_search":
			xs := []int32{}
			for i := 0; i < n; i++ {
				xs = append(xs, int32(i*3))
			}
			for q := 0; q < 4*n; q++ {
				seed = lcg(seed)
				i, found := slices.BinarySearch(xs, int32(seed%(3*int64(n))))
				if found {
					check += int64(i) + 1000000
				} else {
					check += int64(i)
				}
			}
		default:
			panic("unknown workload")
		}
	}
	fmt.Printf("%s check=%d\n", work, check)
}
