// Reads [[["cell",...],...], ...] (a list of tables) and prints each table
// formatted by text/tabwriter (minwidth 0, padding 3, ' '), as a JSON list.
package main

import (
	"bytes"
	"encoding/json"
	"os"
	"strings"
	"text/tabwriter"
)

func main() {
	var tables [][][]string
	if err := json.NewDecoder(os.Stdin).Decode(&tables); err != nil {
		panic(err)
	}
	out := []string{}
	for _, t := range tables {
		var b bytes.Buffer
		w := tabwriter.NewWriter(&b, 0, 8, 3, ' ', 0)
		for _, row := range t {
			w.Write([]byte(strings.Join(row, "\t") + "\n"))
		}
		w.Flush()
		out = append(out, b.String())
	}
	json.NewEncoder(os.Stdout).Encode(out)
}
