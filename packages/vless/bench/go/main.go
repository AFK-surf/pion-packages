package main

import (
	"bytes"
	"encoding/binary"
	"encoding/hex"
	"fmt"
	"os"
	"strconv"
	"strings"

	"github.com/xtls/xray-core/common/net"
	"github.com/xtls/xray-core/common/protocol"
	"github.com/xtls/xray-core/common/uuid"
	"github.com/xtls/xray-core/proxy/vless"
	"github.com/xtls/xray-core/proxy/vless/encoding"
)

const vision = "xtls-rprx-vision"

func must(err error) {
	if err != nil {
		panic(err)
	}
}

func user() *protocol.MemoryUser {
	id, err := uuid.ParseString("00112233-4455-6677-8899-aabbccddeeff")
	must(err)
	return &protocol.MemoryUser{Account: &vless.MemoryAccount{ID: protocol.NewID(id)}}
}

func fixtures(u *protocol.MemoryUser) [][]byte {
	label := strings.Repeat("a", 63)
	maxDomain := strings.Repeat(label+".", 3) + strings.Repeat("a", 61)
	requests := []protocol.RequestHeader{
		{User: u, Command: protocol.RequestCommandTCP, Port: 443, Address: net.DomainAddress("example.org")},
		{User: u, Command: protocol.RequestCommandTCP, Port: 8443, Address: net.IPAddress([]byte{192, 0, 2, 42})},
		{User: u, Command: protocol.RequestCommandUDP, Port: 53, Address: net.ParseAddress("2001:db8::42")},
		{User: u, Command: protocol.RequestCommandMux},
		{User: u, Command: protocol.RequestCommandTCP, Port: 443, Address: net.DomainAddress(maxDomain)},
	}
	var out [][]byte
	for i := range requests {
		var wire bytes.Buffer
		addons := new(encoding.Addons)
		if i == 0 {
			addons.Flow = vision
		}
		must(encoding.EncodeRequestHeader(&wire, &requests[i], addons))
		out = append(out, wire.Bytes())
	}
	for _, flow := range []string{"", vision} {
		var wire bytes.Buffer
		must(encoding.EncodeResponseHeader(&wire, &requests[0], &encoding.Addons{Flow: flow}))
		out = append(out, wire.Bytes())
	}
	payload := make([]byte, 128)
	for i := range payload {
		payload[i] = byte(i*31 + 7)
	}
	return append(out, encodeUDP(payload))
}

func encodeUDP(payload []byte) []byte {
	return append(binary.BigEndian.AppendUint16(nil, uint16(len(payload))), payload...)
}

func roundtrip(index int, wire []byte, validator *vless.MemoryValidator) []byte {
	r := bytes.NewReader(wire)
	var w bytes.Buffer
	switch {
	case index < 5:
		header, addons, _, err := encoding.DecodeRequestHeader(false, nil, r, validator)
		must(err)
		must(encoding.EncodeRequestHeader(&w, header, addons))
	case index < 7:
		header := new(protocol.RequestHeader)
		addons, err := encoding.DecodeResponseHeader(r, header)
		must(err)
		must(encoding.EncodeResponseHeader(&w, header, addons))
	default:
		if len(wire) < 2 || int(binary.BigEndian.Uint16(wire)) != len(wire)-2 {
			panic("invalid datagram frame")
		}
		return encodeUDP(wire[2:])
	}
	if r.Len() != 0 {
		panic("unexpected trailing payload")
	}
	return w.Bytes()
}

func main() {
	u := user()
	if os.Args[1] == "emit" {
		for _, wire := range fixtures(u) {
			fmt.Printf("%x\n", wire)
		}
		return
	}
	validator := new(vless.MemoryValidator)
	must(validator.Add(u))
	corpus, err := os.ReadFile(os.Args[2])
	must(err)
	lines := strings.Split(strings.TrimSuffix(string(corpus), "\n"), "\n")
	if os.Args[1] != "check-domains" && len(lines) != 8 {
		panic("expected eight vectors")
	}
	vectors := make([][]byte, len(lines))
	for i, line := range lines {
		vectors[i], err = hex.DecodeString(line)
		must(err)
	}
	if os.Args[1] == "check-domains" {
		for _, wire := range vectors {
			_, _, _, err := encoding.DecodeRequestHeader(false, nil, bytes.NewReader(wire), validator)
			fmt.Println(err == nil)
		}
		return
	}
	if os.Args[1] == "check" {
		for i, wire := range vectors {
			fmt.Printf("%x\n", roundtrip(i, wire, validator))
		}
		return
	}
	rounds, err := strconv.Atoi(os.Args[3])
	must(err)
	hash := uint64(14695981039346656037)
	for range rounds {
		for i, wire := range vectors {
			for _, octet := range roundtrip(i, wire, validator) {
				hash = (hash ^ uint64(octet)) * 1099511628211
			}
		}
	}
	fmt.Printf("%d\n", hash)
}
