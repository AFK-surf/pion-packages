package main

import (
	"bytes"
	"os"
	"strconv"
	"unicode/utf8"
)

func floorUTF8End(row []byte, end int) int {
	for end > 0 && !utf8.RuneStart(row[end]) {
		end--
	}
	return end
}

func main() {
	input, err := os.ReadFile(os.Args[1])
	if err != nil {
		panic(err)
	}
	var out []byte
	for _, row := range bytes.Split(input, []byte{'\n'}) {
		text := string(row)
		limit := len(text) / 2
		out = append(out, text[:floorUTF8End([]byte(text), limit)]...)
		end := floorUTF8End(row, limit)
		out = append(out, '\t')
		out = strconv.AppendInt(out, int64(end), 10)
		out = append(out, '\n')
	}
	out = append(out, '\n')
	if _, err := os.Stdout.Write(out); err != nil {
		panic(err)
	}
}
