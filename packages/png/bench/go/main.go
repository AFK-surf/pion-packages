package main

import (
	"bytes"
	"compress/zlib"
	"encoding/binary"
	"fmt"
	"hash/crc32"
	"image"
	"image/color"
	"image/png"
	"os"
	"path/filepath"
	"strconv"
)

func fnv1a64(b []byte) uint64 {
	var h uint64 = 14695981039346656037
	for _, v := range b {
		h ^= uint64(v)
		h *= 1099511628211
	}
	return h
}

func imageToNRGBA8(img image.Image) []byte {
	b := img.Bounds()
	w, h := b.Dx(), b.Dy()
	out := make([]byte, w*h*4)
	switch im := img.(type) {
	case *image.NRGBA:
		if im.Stride == w*4 && b.Min.X == 0 && b.Min.Y == 0 {
			copy(out, im.Pix[:w*h*4])
			return out
		}
		for y := 0; y < h; y++ {
			for x := 0; x < w; x++ {
				c := im.NRGBAAt(b.Min.X+x, b.Min.Y+y)
				o := (y*w + x) * 4
				out[o], out[o+1], out[o+2], out[o+3] = c.R, c.G, c.B, c.A
			}
		}
		return out
	case *image.NRGBA64:
		for y := 0; y < h; y++ {
			for x := 0; x < w; x++ {
				c := im.NRGBA64At(b.Min.X+x, b.Min.Y+y)
				o := (y*w + x) * 4
				out[o], out[o+1], out[o+2], out[o+3] = uint8(c.R>>8), uint8(c.G>>8), uint8(c.B>>8), uint8(c.A>>8)
			}
		}
		return out
	case *image.Gray:
		for y := 0; y < h; y++ {
			for x := 0; x < w; x++ {
				v := im.GrayAt(b.Min.X+x, b.Min.Y+y).Y
				o := (y*w + x) * 4
				out[o], out[o+1], out[o+2], out[o+3] = v, v, v, 255
			}
		}
		return out
	case *image.Paletted:
		pal := im.Palette
		lut := make([]color.NRGBA, len(pal))
		for i, c := range pal {
			lut[i] = color.NRGBAModel.Convert(c).(color.NRGBA)
		}
		for y := 0; y < h; y++ {
			for x := 0; x < w; x++ {
				c := lut[im.ColorIndexAt(b.Min.X+x, b.Min.Y+y)]
				o := (y*w + x) * 4
				out[o], out[o+1], out[o+2], out[o+3] = c.R, c.G, c.B, c.A
			}
		}
		return out
	default:
		for y := 0; y < h; y++ {
			for x := 0; x < w; x++ {
				c := color.NRGBAModel.Convert(img.At(b.Min.X+x, b.Min.Y+y)).(color.NRGBA)
				o := (y*w + x) * 4
				out[o], out[o+1], out[o+2], out[o+3] = c.R, c.G, c.B, c.A
			}
		}
		return out
	}
}

func writeChunk(buf *bytes.Buffer, tag string, payload []byte) {
	var lenBuf [4]byte
	binary.BigEndian.PutUint32(lenBuf[:], uint32(len(payload)))
	buf.Write(lenBuf[:])
	buf.WriteString(tag)
	buf.Write(payload)
	h := crc32.NewIEEE()
	h.Write([]byte(tag))
	h.Write(payload)
	var crcBuf [4]byte
	binary.BigEndian.PutUint32(crcBuf[:], h.Sum32())
	buf.Write(crcBuf[:])
}

func writeAdam7RGBA(w, h int, pix []byte) []byte {
	passes := [][4]int{
		{0, 0, 8, 8}, {4, 0, 8, 8}, {0, 4, 4, 8}, {2, 0, 4, 4},
		{0, 2, 2, 4}, {1, 0, 2, 2}, {0, 1, 1, 2},
	}
	var raw bytes.Buffer
	for _, p := range passes {
		x0, y0, dx, dy := p[0], p[1], p[2], p[3]
		pw := (w - x0 + dx - 1) / dx
		ph := (h - y0 + dy - 1) / dy
		if pw <= 0 || ph <= 0 {
			continue
		}
		for py := 0; py < ph; py++ {
			raw.WriteByte(0)
			y := y0 + py*dy
			for px := 0; px < pw; px++ {
				x := x0 + px*dx
				o := (y*w + x) * 4
				raw.Write(pix[o : o+4])
			}
		}
	}
	var zbuf bytes.Buffer
	zw := zlib.NewWriter(&zbuf)
	zw.Write(raw.Bytes())
	zw.Close()

	var out bytes.Buffer
	out.Write([]byte{0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A})
	var ihdr [13]byte
	binary.BigEndian.PutUint32(ihdr[0:4], uint32(w))
	binary.BigEndian.PutUint32(ihdr[4:8], uint32(h))
	ihdr[8], ihdr[9], ihdr[10], ihdr[11], ihdr[12] = 8, 6, 0, 0, 1
	writeChunk(&out, "IHDR", ihdr[:])
	writeChunk(&out, "IDAT", zbuf.Bytes())
	writeChunk(&out, "IEND", nil)
	return out.Bytes()
}

func generateCorpus(dir string) error {
	w, h := 512, 512

	// 1. RGBA 8-bit
	rgba := image.NewNRGBA(image.Rect(0, 0, w, h))
	for y := 0; y < h; y++ {
		for x := 0; x < w; x++ {
			o := (y*w + x) * 4
			rgba.Pix[o] = uint8((x*255/w + (y/16)*7) & 255)
			rgba.Pix[o+1] = uint8((y*255/h + (x/32)*5) & 255)
			rgba.Pix[o+2] = uint8(((x + y) * 127 / (w + h)) & 255)
			if (x/16+y/16)%5 == 0 {
				rgba.Pix[o+3] = 200
			} else {
				rgba.Pix[o+3] = 255
			}
		}
	}
	var buf bytes.Buffer
	if err := png.Encode(&buf, rgba); err != nil {
		return err
	}
	if err := os.WriteFile(filepath.Join(dir, "rgba_512x512.png"), buf.Bytes(), 0644); err != nil {
		return err
	}

	// 2. Indexed 8-bit Palette (256 colors)
	pal := make(color.Palette, 256)
	for i := 0; i < 256; i++ {
		pal[i] = color.NRGBA{R: uint8(i), G: uint8(255 - i), B: uint8((i * 7) & 255), A: uint8(128 + (i & 127))}
	}
	indexed := image.NewPaletted(image.Rect(0, 0, w, h), pal)
	for y := 0; y < h; y++ {
		for x := 0; x < w; x++ {
			indexed.SetColorIndex(x, y, uint8((x/2+y/2+(x^y)/16)&255))
		}
	}
	buf.Reset()
	if err := png.Encode(&buf, indexed); err != nil {
		return err
	}
	if err := os.WriteFile(filepath.Join(dir, "indexed_512x512.png"), buf.Bytes(), 0644); err != nil {
		return err
	}

	// 3. 16-bit RGBA64
	rgba16 := image.NewNRGBA64(image.Rect(0, 0, w, h))
	for y := 0; y < h; y++ {
		for x := 0; x < w; x++ {
			rgba16.SetNRGBA64(x, y, color.NRGBA64{
				R: uint16((x * 65535) / w),
				G: uint16((y * 65535) / h),
				B: uint16(((x + y) * 65535) / (w + h)),
				A: 65535,
			})
		}
	}
	buf.Reset()
	if err := png.Encode(&buf, rgba16); err != nil {
		return err
	}
	if err := os.WriteFile(filepath.Join(dir, "rgba16_512x512.png"), buf.Bytes(), 0644); err != nil {
		return err
	}

	// 4. Adam7 Interlaced RGBA8
	adam7 := writeAdam7RGBA(w, h, rgba.Pix)
	if err := os.WriteFile(filepath.Join(dir, "adam7_512x512.png"), adam7, 0644); err != nil {
		return err
	}

	// 5. Grayscale 8-bit
	gray := image.NewGray(image.Rect(0, 0, w, h))
	for y := 0; y < h; y++ {
		for x := 0; x < w; x++ {
			gray.SetGray(x, y, color.Gray{Y: uint8(((x*255)/w + (y*255)/h) / 2)})
		}
	}
	buf.Reset()
	if err := png.Encode(&buf, gray); err != nil {
		return err
	}
	return os.WriteFile(filepath.Join(dir, "gray_512x512.png"), buf.Bytes(), 0644)
}

func main() {
	if len(os.Args) < 3 {
		fmt.Fprintln(os.Stderr, "usage: go_png_bench <gen <dir> | decode <file> <iters> | encode <file> <iters> | encode_size <file>>")
		os.Exit(1)
	}
	mode := os.Args[1]
	if mode == "gen" {
		if err := generateCorpus(os.Args[2]); err != nil {
			fmt.Fprintln(os.Stderr, err)
			os.Exit(1)
		}
		return
	}
	path := os.Args[2]
	data, err := os.ReadFile(path)
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
	if mode == "encode_size" {
		img, err := png.Decode(bytes.NewReader(data))
		if err != nil {
			fmt.Fprintln(os.Stderr, err)
			os.Exit(1)
		}
		var buf bytes.Buffer
		if err := png.Encode(&buf, img); err != nil {
			fmt.Fprintln(os.Stderr, err)
			os.Exit(1)
		}
		fmt.Printf("go_image_png encoded_bytes=%d\n", buf.Len())
		return
	}
	if len(os.Args) < 4 {
		os.Exit(1)
	}
	iters, _ := strconv.Atoi(os.Args[3])
	if mode == "decode" {
		var last []byte
		for k := 0; k < iters; k++ {
			img, err := png.Decode(bytes.NewReader(data))
			if err != nil {
				fmt.Fprintln(os.Stderr, err)
				os.Exit(1)
			}
			last = imageToNRGBA8(img)
		}
		fmt.Printf("mode=decode bytes=%d fnv64=%d\n", len(last), fnv1a64(last))
	} else if mode == "encode" {
		img, err := png.Decode(bytes.NewReader(data))
		if err != nil {
			fmt.Fprintln(os.Stderr, err)
			os.Exit(1)
		}
		var buf bytes.Buffer
		for k := 0; k < iters; k++ {
			buf.Reset()
			if err := png.Encode(&buf, img); err != nil {
				fmt.Fprintln(os.Stderr, err)
				os.Exit(1)
			}
		}
		dec, err := png.Decode(bytes.NewReader(buf.Bytes()))
		if err != nil {
			fmt.Fprintln(os.Stderr, err)
			os.Exit(1)
		}
		check := imageToNRGBA8(dec)
		fmt.Printf("mode=encode bytes=%d fnv64=%d\n", len(check), fnv1a64(check))
	} else {
		os.Exit(1)
	}
}
