# DERP packet framing benchmark

Both programs frame one million DERP SendPacket messages using the
64-byte WireGuard-go transport interoperability fixture from
`packages/wireguard/peer_test.pion` and the same 32-byte destination.
They print the last frame and a running sum of sampled bytes from
all frames. The Go reference uses the Tailscale v1.106.3 DERP package.

Run from the repository root with Pion and Go 1.27.4 or later.

```sh
out=$(mktemp -d)
pionc build --release -o "$out/pion-derp" packages/tailscale/bench/pion
(cd packages/tailscale/bench/go && go build -trimpath -o "$out/go-derp" .)
python3 scripts/bench_compare.py \
  --impl "Pion=$out/pion-derp" --impl "Go=$out/go-derp" --baseline Go \
  --warmup 1 --rounds 5 --ops 1000000 --bytes 96000000
```

The benchmark measures each implementation's own framing path. The Go
path writes to a reusable buffer and the Pion API returns owned bytes.
