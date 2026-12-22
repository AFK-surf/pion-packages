# TURN benchmarks

The benchmark runs 100,000 iterations per process. Send/Data performs both
indications per iteration, for 200,000 packets. ChannelData and Allocate
process one packet each. Throughput counts the encoded bytes once per packet.

Build the Pion program with the compiler revision pinned in the repository's
CI. Build the Go reference against Pion TURN v4.1.4
(`7ca9d6ab0d9491176cf8a22e0e054f4e74ef3ce8`).

```sh
set -eu
work=$(mktemp -d)
pionc build --release -o "$work/pion-turn" packages/turn/bench/pion
git clone --depth 1 --branch v4.1.4 https://github.com/pion/turn.git "$work/go"
mkdir -p "$work/go/cmd/turn-bench"
cp packages/turn/bench/reference.go "$work/go/cmd/turn-bench/main.go"
(cd "$work/go" && go build -o "$work/go-turn" ./cmd/turn-bench)
for mode in channel indication allocate; do
  case "$mode" in
    channel) bytes=26000000; ops=100000 ;;
    indication) bytes=60000000; ops=200000 ;;
    allocate) bytes=10800000; ops=100000 ;;
  esac
  python3 scripts/bench_compare.py --title "TURN $mode" \
    --impl "Pion=$work/pion-turn $mode" --impl "Go=$work/go-turn $mode" \
    --warmup 1 --rounds 9 --bytes "$bytes" --ops "$ops"
done
pionc build --release --emit-ssa "$work/turn.ssa" \
  -o "$work/pion-turn-ssa" packages/turn/bench/pion
```

Each program decodes the frames it encodes and prints the accumulated check
value and final wire bytes. The runner requires matching stdout SHA-256
across both implementations and every trial. The Allocate benchmark includes
client transaction setup and expiry on Pion, plus wire integrity verification
on both implementations. Go also parses the message before verification.
See the [raw samples](../../../docs/data/turn_bench.json).
