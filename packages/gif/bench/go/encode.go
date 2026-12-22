package main

import (
	"encoding/binary"
	"fmt"
	"image"
	"image/color"
	"image/gif"
	"io"
	"os"
)

// The fixture starts with width, height, and frame count as LE16 and an RGB
// palette. The remainder is a sequence of full-canvas 8-bit indexed frames.
func encodeRaw(data []byte, iterations int) error {
	const header = 6 + 256*3
	if len(data) < header {
		return fmt.Errorf("short benchmark input")
	}
	w := int(binary.LittleEndian.Uint16(data[0:2]))
	h := int(binary.LittleEndian.Uint16(data[2:4]))
	count := int(binary.LittleEndian.Uint16(data[4:6]))
	if w == 0 || h == 0 || count == 0 || len(data)-header != w*h*count {
		return fmt.Errorf("invalid benchmark frame data")
	}
	palette := make(color.Palette, 256)
	for i := range palette {
		rgb := data[6+i*3 : 9+i*3]
		palette[i] = color.RGBA{R: rgb[0], G: rgb[1], B: rgb[2], A: 255}
	}
	anim := gif.GIF{
		Config:    image.Config{Width: w, Height: h, ColorModel: palette},
		LoopCount: -1,
	}
	delay := 0
	if count > 1 {
		anim.LoopCount = 0
		delay = 4
	}
	for i := 0; i < count; i++ {
		start := header + i*w*h
		frame := &image.Paletted{
			Pix: data[start : start+w*h], Stride: w, Rect: image.Rect(0, 0, w, h), Palette: palette,
		}
		anim.Image = append(anim.Image, frame)
		anim.Delay = append(anim.Delay, delay)
	}
	for i := 1; i < iterations; i++ {
		if err := gif.EncodeAll(io.Discard, &anim); err != nil {
			return err
		}
	}
	return gif.EncodeAll(os.Stdout, &anim)
}
