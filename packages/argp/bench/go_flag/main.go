// Go flag side of the argp benchmark: the same declaration and output as ../pion_argp.
package main

import (
	"flag"
	"fmt"
	"io"
	"os"
	"strconv"
	"strings"
)

type tags []string

func (t *tags) String() string     { return strings.Join(*t, ",") }
func (t *tags) Set(v string) error { *t = append(*t, v); return nil }

func render(words []string) string {
	fs := flag.NewFlagSet("b", flag.ContinueOnError)
	fs.SetOutput(io.Discard)
	name := fs.String("name", "", "")
	count := fs.Int("count", 0, "")
	verbose := fs.Bool("verbose", false, "")
	var t tags
	fs.Var(&t, "tag", "")
	if err := fs.Parse(words); err != nil {
		return "ERR"
	}
	set := map[string]bool{}
	fs.Visit(func(f *flag.Flag) { set[f.Name] = true })
	n, c := "-", "-"
	if set["name"] {
		n = *name
	}
	if set["count"] {
		c = strconv.Itoa(*count)
	}
	v := "0"
	if *verbose {
		v = "1"
	}
	return "n=" + n + " c=" + c + " v=" + v + " t=" + strings.Join(t, ",") + " a=" + strings.Join(fs.Args(), ",")
}

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		os.Exit(1)
	}
	iters, _ := strconv.Atoi(os.Args[2])
	var lines [][]string
	for _, l := range strings.Split(strings.TrimSuffix(string(data), "\n"), "\n") {
		var w []string
		for _, x := range strings.Split(l, " ") {
			if x != "" {
				w = append(w, x)
			}
		}
		lines = append(lines, w)
	}
	var first strings.Builder
	var total int64
	for it := 0; it < iters; it++ {
		for _, words := range lines {
			r := render(words)
			total += int64(len(r))
			if it == 0 {
				first.WriteString(r)
				first.WriteByte('\n')
			}
		}
	}
	fmt.Print(first.String())
	fmt.Printf("checksum=%d\n", total)
}
