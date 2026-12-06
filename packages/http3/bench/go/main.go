package main

import (
	"bytes"
	"encoding/hex"
	"fmt"
	"io"
	"os"
	"strconv"
	"strings"

	"github.com/quic-go/qpack"
	"github.com/quic-go/quic-go/http3"
	"github.com/quic-go/quic-go/quicvarint"
)

func must(err error) {
	if err != nil {
		panic(err)
	}
}

type codecCtx struct {
	qdec *qpack.Decoder
}

func newCodecCtx() *codecCtx {
	return &codecCtx{
		qdec: qpack.NewDecoder(nil),
	}
}

func frameBytes(ftype uint64, body []byte) []byte {
	out := quicvarint.Append(nil, ftype)
	out = quicvarint.Append(out, uint64(len(body)))
	return append(out, body...)
}

func readFrame(wire []byte) (uint64, []byte) {
	ftype, n1, err := quicvarint.Parse(wire)
	must(err)
	flen, n2, err := quicvarint.Parse(wire[n1:])
	must(err)
	off := n1 + n2
	if uint64(len(wire)-off) != flen {
		panic("frame length mismatch")
	}
	return ftype, wire[off:]
}

func qpackEncode(fields []qpack.HeaderField) []byte {
	var buf bytes.Buffer
	enc := qpack.NewEncoder(&buf)
	for _, hf := range fields {
		must(enc.WriteField(hf))
	}
	must(enc.Close())
	return buf.Bytes()
}

func settingsFrameWire() []byte {
	// Match Http3Config::default() local_settings (max_field_section_size=65536, enable_connect_protocol=1, h3_datagram=1).
	var b []byte
	b = quicvarint.Append(b, 0x06)
	b = quicvarint.Append(b, 65536)
	b = quicvarint.Append(b, 0x08)
	b = quicvarint.Append(b, 1)
	b = quicvarint.Append(b, 0x33)
	b = quicvarint.Append(b, 1)
	return frameBytes(0x04, b)
}

func fixtures() [][]byte {
	payload128 := make([]byte, 128)
	for i := range payload128 {
		payload128[i] = byte(i*31 + 7)
	}
	payload256 := make([]byte, 256)
	for i := range payload256 {
		payload256[i] = byte(i*17 + 3)
	}
	payload32 := make([]byte, 32)
	for i := range payload32 {
		payload32[i] = byte(i*11 + 1)
	}

	reqHeaders := []qpack.HeaderField{
		{Name: ":method", Value: "GET"},
		{Name: ":scheme", Value: "https"},
		{Name: ":authority", Value: "example.com"},
		{Name: ":path", Value: "/"},
		{Name: "accept-encoding", Value: "gzip, deflate, br"},
		{Name: "user-agent", Value: "http3-bench/1.0"},
	}
	respHeaders := []qpack.HeaderField{
		{Name: ":status", Value: "200"},
		{Name: "content-type", Value: "application/json"},
		{Name: "cache-control", Value: "no-cache"},
		{Name: "server", Value: "quic-bench"},
		{Name: "x-request-id", Value: "req-0123456789abcdef"},
	}

	var cap0 bytes.Buffer
	must(http3.WriteCapsule(&cap0, 0, payload128))
	var cap5 bytes.Buffer
	must(http3.WriteCapsule(&cap5, 5, payload32))

	dg := append(quicvarint.Append(nil, 12/4), payload128...)

	return [][]byte{
		frameBytes(0x01, qpackEncode(reqHeaders)),
		frameBytes(0x01, qpackEncode(respHeaders)),
		settingsFrameWire(),
		frameBytes(0x00, payload256),
		cap0.Bytes(),
		cap5.Bytes(),
		dg,
	}
}

func (c *codecCtx) roundtrip(index int, wire []byte) []byte {
	switch index {
	case 0, 1:
		ftype, body := readFrame(wire)
		if ftype != 0x01 {
			panic("expected HEADERS frame")
		}
		hfs, err := c.qdec.DecodeFull(body)
		must(err)
		return frameBytes(0x01, qpackEncode(hfs))
	case 2:
		ftype, body := readFrame(wire)
		if ftype != 0x04 {
			panic("expected SETTINGS frame")
		}
		var maxFS uint64
		var ec, dg bool
		off := 0
		for off < len(body) {
			id, n1, err := quicvarint.Parse(body[off:])
			must(err)
			off += n1
			val, n2, err := quicvarint.Parse(body[off:])
			must(err)
			off += n2
			switch id {
			case 0x06:
				maxFS = val
			case 0x08:
				ec = val == 1
			case 0x33:
				dg = val == 1
			}
		}
		var out []byte
		if maxFS > 0 {
			out = quicvarint.Append(out, 0x06)
			out = quicvarint.Append(out, maxFS)
		}
		if ec {
			out = quicvarint.Append(out, 0x08)
			out = quicvarint.Append(out, 1)
		}
		if dg {
			out = quicvarint.Append(out, 0x33)
			out = quicvarint.Append(out, 1)
		}
		return frameBytes(0x04, out)
	case 3:
		ftype, body := readFrame(wire)
		if ftype != 0x00 {
			panic("expected DATA frame")
		}
		return frameBytes(0x00, body)
	case 4, 5:
		r := bytes.NewReader(wire)
		kind, body, err := http3.ParseCapsule(r)
		must(err)
		payload, err := io.ReadAll(body)
		must(err)
		if r.Len() != 0 {
			panic("trailing capsule bytes")
		}
		var out bytes.Buffer
		must(http3.WriteCapsule(&out, kind, payload))
		return out.Bytes()
	case 6:
		qid, n, err := quicvarint.Parse(wire)
		must(err)
		sid := qid * 4
		return append(quicvarint.Append(nil, sid/4), wire[n:]...)
	default:
		panic("unexpected vector index")
	}
}

func loadCorpus(path string) [][]byte {
	data, err := os.ReadFile(path)
	must(err)
	var vectors [][]byte
	for _, line := range strings.Split(strings.TrimSpace(string(data)), "\n") {
		if line == "" {
			continue
		}
		wire, err := hex.DecodeString(line)
		must(err)
		vectors = append(vectors, wire)
	}
	if len(vectors) != 7 {
		panic("unexpected vector count")
	}
	return vectors
}

func main() {
	if len(os.Args) < 2 {
		os.Exit(2)
	}
	ctx := newCodecCtx()
	switch os.Args[1] {
	case "emit":
		for _, wire := range fixtures() {
			fmt.Println(hex.EncodeToString(wire))
		}
	case "check":
		vectors := loadCorpus(os.Args[2])
		for i, wire := range vectors {
			fmt.Println(hex.EncodeToString(ctx.roundtrip(i, wire)))
		}
	case "bench":
		vectors := loadCorpus(os.Args[2])
		rounds, err := strconv.Atoi(os.Args[3])
		must(err)
		hash := uint64(14695981039346656037)
		for range rounds {
			for i, wire := range vectors {
				out := ctx.roundtrip(i, wire)
				for _, b := range out {
					hash = (hash ^ uint64(b)) * 1099511628211
				}
			}
		}
		fmt.Println(hash)
	default:
		os.Exit(2)
	}
}
