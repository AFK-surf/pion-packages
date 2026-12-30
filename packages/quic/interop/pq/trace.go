package main

import (
	"sync"

	"github.com/quic-go/quic-go/qlog"
	"github.com/quic-go/quic-go/qlogwriter"
)

// cryptoTrace records the decrypted CRYPTO spans reported by the reference
// endpoint. The Python driver measures UDP datagram size and address budget.
type cryptoTrace struct {
	mu                                            sync.Mutex
	clientInitial, serverInitial, serverHandshake cryptoSpans
}

type cryptoSpans struct {
	offsets map[int64]bool
	end     int64
}

func (t *cryptoTrace) AddProducer() qlogwriter.Recorder { return t }
func (t *cryptoTrace) SupportsSchemas(s string) bool    { return s == qlog.EventSchema }
func (t *cryptoTrace) Close() error                     { return nil }

func (t *cryptoTrace) RecordEvent(event qlogwriter.Event) {
	t.mu.Lock()
	defer t.mu.Unlock()
	switch event := event.(type) {
	case qlog.PacketReceived:
		if event.Header.PacketType == qlog.PacketTypeInitial {
			t.clientInitial.record(event.Frames)
		}
	case qlog.PacketSent:
		switch event.Header.PacketType {
		case qlog.PacketTypeInitial:
			t.serverInitial.record(event.Frames)
		case qlog.PacketTypeHandshake:
			t.serverHandshake.record(event.Frames)
		}
	}
}

func (s *cryptoSpans) record(frames []qlog.Frame) {
	for _, frame := range frames {
		crypto, ok := frame.Frame.(*qlog.CryptoFrame)
		if !ok {
			continue
		}
		if s.offsets == nil {
			s.offsets = make(map[int64]bool)
		}
		s.offsets[crypto.Offset] = true
		s.end = max(s.end, crypto.Offset+crypto.Length)
	}
}
