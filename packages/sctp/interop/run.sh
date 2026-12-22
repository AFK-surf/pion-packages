#!/bin/sh
# Interoperability with dcSCTP (Chromium) and, with USRSCTP_DIR set to its sources, usrsctp (Firefox): handshakes from
# either side and crossed, DCEP both ways, messages up to 256 KiB, partial reliability, stream resets, heartbeats and
# shutdown, with and without message interleaving and packet loss. Builds in $OUT_DIR.
set -eu
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
OUT_DIR="${OUT_DIR:-$(mktemp -d)}"
PIONC="${PIONC:-pionc}"
mkdir -p "$OUT_DIR"
"$PIONC" build --release -o "$OUT_DIR/pion_end" "$DIR/pion"
CARGO_TARGET_DIR="$OUT_DIR/target" cargo build --quiet --release --locked --manifest-path "$DIR/dcsctp/Cargo.toml"
echo "== dcSCTP"
"$OUT_DIR/target/release/sctp-interop" "$OUT_DIR/pion_end"
if [ -n "${USRSCTP_DIR:-}" ]; then
  LIB="$USRSCTP_DIR/usrsctplib"
  cc -O2 -w -D__Userspace__ -DSCTP_SIMPLE_ALLOCATOR -DSCTP_PROCESS_LEVEL_LOCKS -D_GNU_SOURCE -DHAVE_STDATOMIC_H \
    -DHAVE_SYS_QUEUE_H -DHAVE_LINUX_IF_ADDR_H -DHAVE_LINUX_RTNETLINK_H -DHAVE_NETINET_IP_ICMP_H -DHAVE_NET_ROUTE_H \
    -I "$LIB" -o "$OUT_DIR/usrsctp_end" "$DIR/usrsctp/peer.c" "$LIB"/*.c "$LIB"/netinet/*.c "$LIB"/netinet6/*.c -lpthread
  echo "== usrsctp"
  "$OUT_DIR/target/release/sctp-interop" "$OUT_DIR/pion_end" "$OUT_DIR/usrsctp_end"
fi
