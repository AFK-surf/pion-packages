package main

import (
	"bufio"
	"bytes"
	"encoding/hex"
	"fmt"

	"tailscale.com/derp"
)

func fixture(text string) []byte {
	value, err := hex.DecodeString(text)
	if err != nil {
		panic(err)
	}
	return value
}

func main() {
	packet := fixture("04000000fedb70fc0100000000000000c6095add70016835fc8c79391fd1438bc7d197945dde33083e3fb31f151bfafde5aefaaedfbfe1f6b7706e33d3bbeddb")
	destination := fixture("de9edb7d7b7dc1b4d35b61c2ece435373f8343c85b78674dadfc7e146f882b4f")
	body := make([]byte, len(destination)+len(packet))
	var frame bytes.Buffer
	writer := bufio.NewWriter(&frame)
	var total int64
	for i := 0; i < 1000000; i++ {
		copy(body, destination)
		copy(body[len(destination):], packet)
		frame.Reset()
		if err := derp.WriteFrame(writer, derp.FrameSendPacket, body); err != nil {
			panic(err)
		}
		total += int64(frame.Bytes()[i%frame.Len()])
	}
	fmt.Printf("%x\n%d\n", frame.Bytes(), total)
}
