package main

import (
	"image"
	"image/color"
	"image/gif"
	"os"
)

// generateLong writes a 960x540 animation. With full set, every frame repaints the
// canvas. Otherwise the frames after the first repaint a moving region through a
// transparent mask, and every eighth one restores what it covered.
func generateLong(path string, count int, full bool) error {
	const w, h = 960, 540
	pal := buildPalette256()
	pal[255] = color.RGBA{}
	g := &gif.GIF{Config: image.Config{ColorModel: pal, Width: w, Height: h}}
	for f := 0; f < count; f++ {
		rect := image.Rect(0, 0, w, h)
		disposal := byte(gif.DisposalNone)
		if !full && f > 0 {
			x, y := (f*37)%(w-320), (f*23)%(h-180)
			rect = image.Rect(x, y, x+320, y+180)
			if f%8 == 7 {
				disposal = gif.DisposalPrevious
			}
		}
		img := image.NewPaletted(rect, pal)
		for y := rect.Min.Y; y < rect.Max.Y; y++ {
			row := img.Pix[(y-rect.Min.Y)*img.Stride:]
			for x := rect.Min.X; x < rect.Max.X; x++ {
				ci := uint8((x/6 + y/7 + ((x ^ (y * 3)) >> 3) + f*5) % 255)
				if f > 0 && !full && (x/12+y/9)%3 == 0 {
					ci = 255
				}
				row[x-rect.Min.X] = ci
			}
		}
		g.Image = append(g.Image, img)
		g.Delay = append(g.Delay, 7)
		g.Disposal = append(g.Disposal, disposal)
	}
	out, err := os.Create(path)
	if err != nil {
		return err
	}
	if err := gif.EncodeAll(out, g); err != nil {
		out.Close()
		return err
	}
	return out.Close()
}
