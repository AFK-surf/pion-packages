package main

import (
	"bytes"
	"encoding/hex"
	"fmt"
	"io"
	"net/netip"
	"os"
	"strconv"
	"strings"

	"github.com/quic-go/quic-go/http3"
	"github.com/quic-go/quic-go/quicvarint"
)

func must(err error) {
	if err != nil {
		panic(err)
	}
}

func address(id uint64, prefix netip.Prefix) []byte {
	body := quicvarint.Append(nil, id)
	version := byte(4)
	if prefix.Addr().Is6() {
		version = 6
	}
	body = append(body, version)
	body = append(body, prefix.Addr().AsSlice()...)
	return append(body, byte(prefix.Bits()))
}

func ipRange(start, end netip.Addr, protocol byte) []byte {
	version := byte(4)
	if start.Is6() {
		version = 6
	}
	body := append([]byte{version}, start.AsSlice()...)
	return append(append(body, end.AsSlice()...), protocol)
}

func capsule(kind http3.CapsuleType, body []byte) []byte {
	var out bytes.Buffer
	must(http3.WriteCapsule(&out, kind, body))
	return out.Bytes()
}

func fixtures() [][]byte {
	packet := make([]byte, 128)
	packet[0] = 0x45
	for i := 20; i < len(packet); i++ {
		packet[i] = byte(i*31 + 7)
	}
	return [][]byte{
		quicvarint.Append(nil, 37),
		quicvarint.Append(nil, 151288809941952652),
		capsule(0, append([]byte{0}, packet...)),
		capsule(0, append(quicvarint.Append(nil, 64), 255)),
		capsule(1, address(0, netip.MustParsePrefix("192.0.2.42/32"))),
		capsule(2, address(1, netip.MustParsePrefix("::/128"))),
		capsule(3, ipRange(netip.MustParseAddr("192.0.2.0"), netip.MustParseAddr("192.0.2.41"), 0)),
	}
}

func readIP(r *bytes.Reader, version byte) netip.Addr {
	size := 4
	switch version {
	case 4:
	case 6:
		size = 16
	default:
		panic("invalid IP version")
	}
	var octets [16]byte
	_, err := io.ReadFull(r, octets[:size])
	must(err)
	ip, ok := netip.AddrFromSlice(octets[:size])
	if !ok {
		panic("invalid address")
	}
	return ip
}

func roundtrip(index int, wire []byte) []byte {
	if index < 2 {
		value, consumed, err := quicvarint.Parse(wire)
		must(err)
		if consumed != len(wire) {
			panic("trailing varint bytes")
		}
		return quicvarint.Append(nil, value)
	}
	r := bytes.NewReader(wire)
	kind, body, err := http3.ParseCapsule(r)
	must(err)
	payload, err := io.ReadAll(body)
	must(err)
	if r.Len() != 0 {
		panic("unexpected trailing capsule")
	}
	input := bytes.NewReader(payload)
	var output []byte
	switch kind {
	case 0:
		context, consumed, err := quicvarint.Parse(payload)
		must(err)
		packet := payload[consumed:]
		if context == 0 && (len(packet) == 0 ||
			!(packet[0]>>4 == 4 && len(packet) >= 20 || packet[0]>>4 == 6 && len(packet) >= 40)) {
			panic("invalid IP datagram")
		}
		output = append(quicvarint.Append(nil, context), packet...)
	case 1, 2:
		for input.Len() != 0 {
			id, err := quicvarint.Read(input)
			must(err)
			version, err := input.ReadByte()
			must(err)
			ip := readIP(input, version)
			bits, err := input.ReadByte()
			must(err)
			prefix := netip.PrefixFrom(ip, int(bits))
			if !prefix.IsValid() || prefix.Masked() != prefix {
				panic("invalid address prefix")
			}
			output = append(output, address(id, prefix)...)
		}
	case 3:
		for input.Len() != 0 {
			version, err := input.ReadByte()
			must(err)
			start := readIP(input, version)
			end := readIP(input, version)
			protocol, err := input.ReadByte()
			must(err)
			if start.Compare(end) > 0 {
				panic("invalid range")
			}
			output = append(output, ipRange(start, end, protocol)...)
		}
	default:
		panic("unexpected capsule type")
	}
	return capsule(kind, output)
}

func main() {
	if os.Args[1] == "emit" {
		for _, wire := range fixtures() {
			fmt.Printf("%x\n", wire)
		}
		return
	}
	corpus, err := os.ReadFile(os.Args[2])
	must(err)
	lines := strings.Split(strings.TrimSuffix(string(corpus), "\n"), "\n")
	if len(lines) != 7 {
		panic("expected seven vectors")
	}
	vectors := make([][]byte, len(lines))
	for i, line := range lines {
		vectors[i], err = hex.DecodeString(line)
		must(err)
	}
	if os.Args[1] == "check" {
		for i, wire := range vectors {
			fmt.Printf("%x\n", roundtrip(i, wire))
		}
		return
	}
	rounds, err := strconv.Atoi(os.Args[3])
	must(err)
	hash := uint64(14695981039346656037)
	for range rounds {
		for i, wire := range vectors {
			for _, octet := range roundtrip(i, wire) {
				hash = (hash ^ uint64(octet)) * 1099511628211
			}
		}
	}
	fmt.Printf("%d\n", hash)
}
