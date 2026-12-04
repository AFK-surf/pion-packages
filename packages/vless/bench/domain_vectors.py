"""Cross-check VLESS domain-address acceptance using the same wire on both sides."""
import subprocess
import sys
from pathlib import Path

VALID = (
    b"_svc.Example-42",
    b"192.0.2.1",
    b"[192.0.2.1]",
    b"2001:db8::42",
    b"[::1]",
    b"[fe80::abcd]",
    b"[::ffff:192.0.2.1]",
    b"2001:db8:0:1:2:3:4:5",
)
INVALID = (
    b"bad name",
    b"bad/name",
    "café.example".encode(),
    b"a\xff",
    b"[2001::db8::42]",
    b"[::ffff:192.00.2.1]",
    b"[2001:db8:0:1:2:3:4]",
    b"[2001:db8:0:1:2:3:4:5::]",
    b"[fe80::1%eth0]",
    b"[:::1]",
    b"2001:db8::42/64",
    b"fe80::1",
    b"[::1]:443",
)


def main():
    pion, go, output = sys.argv[1:]
    prefix = bytes.fromhex("0000112233445566778899aabbccddeeff000101bb02")
    domains = VALID + INVALID
    expected = ["true"] * len(VALID) + ["false"] * len(INVALID)
    Path(output).write_text("".join(
        (prefix + bytes([len(host)]) + host).hex() + "\n" for host in domains
    ), encoding="ascii")
    for program in (pion, go):
        actual = subprocess.check_output([program, "check-domains", output], text=True).splitlines()
        if actual != expected:
            for host, want, got in zip(domains, expected, actual):
                if want != got:
                    print(f"{program}: {host!r}: expected {want}, got {got}", file=sys.stderr)
            raise SystemExit(f"{program}: domain acceptance mismatch ({len(actual)} results)")
    print(f"Domain acceptance matches for {len(VALID)} accepted and {len(INVALID)} rejected vectors.")


if __name__ == "__main__":
    main()
