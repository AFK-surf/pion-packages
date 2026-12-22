// Reference driver: golang.org/x/image/tiff.
//
//	decode <file> <iters>  decodes to RGBA8 and writes the last result
//	hash <file>...         prints the size and the FNV-1a hash of the RGBA8 of each file
package main

import (
	"bytes"
	"fmt"
	"hash/fnv"
	"image"
	"image/color"
	"os"
	"path/filepath"
	"strconv"

	"golang.org/x/image/tiff"
)

func rgba8(img image.Image) []byte {
	b := img.Bounds()
	n := b.Dx() * b.Dy()
	switch m := img.(type) {
	case *image.RGBA:
		// Opaque RGB; associated alpha goes through the colour model below.
		if m.Opaque() {
			return m.Pix
		}
	case *image.NRGBA:
		return m.Pix
	case *image.Gray:
		out := make([]byte, n*4)
		for i, v := range m.Pix {
			out[i*4], out[i*4+1], out[i*4+2], out[i*4+3] = v, v, v, 255
		}
		return out
	case *image.RGBA64:
		if m.Opaque() {
			out := make([]byte, n*4)
			for i := range out {
				out[i] = m.Pix[i*2]
			}
			return out
		}
	}
	out := make([]byte, 0, n*4)
	for y := b.Min.Y; y < b.Max.Y; y++ {
		for x := b.Min.X; x < b.Max.X; x++ {
			c := color.NRGBAModel.Convert(img.At(x, y)).(color.NRGBA)
			out = append(out, c.R, c.G, c.B, c.A)
		}
	}
	return out
}

func main() {
	if len(os.Args) == 4 && os.Args[1] == "decode" {
		data, err := os.ReadFile(os.Args[2])
		if err != nil {
			panic(err)
		}
		iters, _ := strconv.Atoi(os.Args[3])
		var out []byte
		for i := 0; i < iters; i++ {
			img, err := tiff.Decode(bytes.NewReader(data))
			if err != nil {
				panic(err)
			}
			out = rgba8(img)
		}
		os.Stdout.Write(out)
		return
	}
	if len(os.Args) > 2 && os.Args[1] == "hash" {
		for _, path := range os.Args[2:] {
			data, err := os.ReadFile(path)
			if err != nil {
				panic(err)
			}
			img, err := tiff.Decode(bytes.NewReader(data))
			if err != nil {
				fmt.Printf("%s error: %v\n", filepath.Base(path), err)
				continue
			}
			h := fnv.New32a()
			h.Write(rgba8(img))
			fmt.Printf("%s %dx%d %d\n", filepath.Base(path), img.Bounds().Dx(), img.Bounds().Dy(), h.Sum32())
		}
		return
	}
	fmt.Fprintln(os.Stderr, "usage: go_tiff_bench decode <file> <iters> | hash <file>...")
	os.Exit(2)
}
