// Reference for packages/par: the same work on a goroutine pool.
// par_bench <map|pipe> <workers> <items> <steps per item>
package main

import (
	"fmt"
	"os"
	"strconv"
	"sync"
	"sync/atomic"
)

func mix(seed, steps int) uint32 {
	x := uint32(seed)*2654435761 + 1
	for i := 0; i < steps; i++ {
		x ^= x << 13
		x ^= x >> 17
		x ^= x << 5
	}
	return x
}

type product struct {
	i int
	v uint32
}

func main() {
	mode := os.Args[1]
	workers, _ := strconv.Atoi(os.Args[2])
	n, _ := strconv.Atoi(os.Args[3])
	steps, _ := strconv.Atoi(os.Args[4])
	var next atomic.Int64
	var wg sync.WaitGroup
	hash := uint32(0)
	pool := func(f func(i int)) {
		for k := 0; k < workers; k++ {
			wg.Add(1)
			go func() {
				defer wg.Done()
				for i := int(next.Add(1)) - 1; i < n; i = int(next.Add(1)) - 1 {
					f(i)
				}
			}()
		}
	}
	if mode == "map" {
		out := make([]uint32, n)
		pool(func(i int) { out[i] = mix(i, steps) })
		wg.Wait()
		for _, v := range out {
			hash = hash*31 + v
		}
	} else {
		queue := make(chan product, 2*workers)
		pool(func(i int) { queue <- product{i, mix(i, steps)} })
		go func() { wg.Wait(); close(queue) }()
		for p := range queue {
			hash += p.v * (uint32(p.i)*2 + 1)
		}
	}
	fmt.Printf("%s items=%d hash=%d\n", mode, n, hash)
}
