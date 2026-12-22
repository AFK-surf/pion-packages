// This benchmark is copied into cmd/turn-bench of the pinned Pion TURN checkout
// to access the upstream internal/proto package.
package main

import (
	"encoding/binary"
	"fmt"
	"net"
	"os"

	"github.com/pion/stun/v3"
	"github.com/pion/turn/v4/internal/proto"
)

const rounds = 100000

func require(err error) {
	if err != nil {
		panic(err)
	}
}

func main() {
	mode := os.Args[1]
	peer := proto.PeerAddress{IP: net.IPv4(192, 0, 2, 1), Port: 3478}
	payload := make([]byte, 255)
	key := stun.NewLongTermIntegrity("alice", "example.org", "example")
	var tx [12]byte
	var last []byte
	var sum int

	for i := 0; i < rounds; i++ {
		binary.BigEndian.PutUint32(tx[8:], uint32(i))
		payload[0] = byte(i)
		switch mode {
		case "channel":
			ch := proto.ChannelData{Number: 0x4000, Data: payload}
			ch.Encode()
			last = ch.Raw
			decoded := proto.ChannelData{Raw: last}
			require(decoded.Decode())
			sum += int(decoded.Data[0]) + len(decoded.Data)
		case "indication":
			for _, method := range []stun.Method{stun.MethodSend, stun.MethodData} {
				m := stun.MustBuild(stun.NewTransactionIDSetter(tx),
					stun.NewType(method, stun.ClassIndication), peer, proto.Data(payload), stun.Fingerprint)
				last = m.Raw
				decoded := &stun.Message{Raw: last}
				require(decoded.Decode())
				require(stun.Fingerprint.Check(decoded))
				var addr proto.PeerAddress
				var data proto.Data
				require(addr.GetFrom(decoded))
				require(data.GetFrom(decoded))
				sum += int(data[0]) + len(data)
			}
		case "allocate":
			m := new(stun.Message)
			require(m.Build(
				stun.NewTransactionIDSetter(tx),
				proto.AllocateRequest(),
				proto.RequestedTransport{Protocol: proto.ProtoUDP},
				stun.NewUsername("alice"),
				stun.NewRealm("example.org"),
				stun.NewNonce("benchmark-nonce"),
				key,
				stun.Fingerprint,
			))
			last = m.Raw
			decoded := &stun.Message{Raw: last}
			require(decoded.Decode())
			require(key.Check(decoded))
			require(stun.Fingerprint.Check(decoded))
			sum += len(last)
		default:
			panic("unknown benchmark")
		}
	}
	fmt.Printf("%d %x\n", sum, last)
}
