// Secondary reference: Go image/jpeg. It always writes 4:2:0 chroma, so it transforms a quarter of the chroma
// blocks the 4:4:4 encoders do.
package main

import (
	"bytes"
	"fmt"
	"image"
	"image/jpeg"
	"os"
	"strconv"
)

func main() {
	if len(os.Args) < 7 || os.Args[1] != "encode" {
		os.Exit(2)
	}
	rgba, err := os.ReadFile(os.Args[2])
	if err != nil {
		os.Exit(2)
	}
	w, _ := strconv.Atoi(os.Args[3])
	h, _ := strconv.Atoi(os.Args[4])
	q, _ := strconv.Atoi(os.Args[5])
	iters, _ := strconv.Atoi(os.Args[6])
	img := &image.RGBA{Pix: rgba, Stride: w * 4, Rect: image.Rect(0, 0, w, h)}
	var last []byte
	for k := 0; k < iters; k++ {
		var buf bytes.Buffer
		buf.Grow(len(rgba) / 4)
		if err := jpeg.Encode(&buf, img, &jpeg.Options{Quality: q}); err != nil {
			os.Exit(1)
		}
		last = buf.Bytes()
	}
	if len(os.Args) >= 8 {
		if err := os.WriteFile(os.Args[7], last, 0o644); err != nil {
			os.Exit(1)
		}
	}
	n := len(last)
	valid := 0
	if n > 4 && last[0] == 0xFF && last[1] == 0xD8 && last[n-2] == 0xFF && last[n-1] == 0xD9 {
		valid = 1
	}
	fmt.Printf("jpeg_encode width=%d height=%d components=3 quality=%d iters=%d valid=%d\n", w, h, q, iters, valid)
}
