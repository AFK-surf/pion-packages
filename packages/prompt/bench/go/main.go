// Line-editor replay with golang.org/x/term: feed a raw key script, print every line.
// Usage: prompt_go_bench <keys-file>
package main

import (
	"bufio"
	"fmt"
	"io"
	"os"

	"golang.org/x/term"
)

type replay struct {
	data []byte
	out  int
}

func (r *replay) Read(p []byte) (int, error) {
	if len(r.data) == 0 {
		return 0, io.EOF
	}
	n := copy(p, r.data[:min(len(p), 4096, len(r.data))])
	r.data = r.data[n:]
	return n, nil
}

func (r *replay) Write(p []byte) (int, error) {
	r.out += len(p)
	return len(p), nil
}

func main() {
	data, err := os.ReadFile(os.Args[1])
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(2)
	}
	rw := &replay{data: data}
	t := term.NewTerminal(rw, "> ")
	w := bufio.NewWriterSize(os.Stdout, 1<<16)
	n := 0
	for {
		line, err := t.ReadLine()
		if err != nil {
			break
		}
		w.WriteString(line)
		w.WriteByte('\n')
		n++
	}
	fmt.Fprintf(w, "lines=%d\n", n)
	w.Flush()
}
