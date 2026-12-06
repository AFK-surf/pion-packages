"""Real TCP and UDP interop with OpenSSL and quic-go on loopback."""

import argparse
from contextlib import contextmanager
from pathlib import Path
import secrets
import select
import socket
import subprocess
import tempfile
import time


@contextmanager
def process(argv):
    with subprocess.Popen(argv, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                          text=True, bufsize=1) as child:
        child.commands = []
        child.transcript = []
        try:
            yield child
        finally:
            if child.poll() is None:
                child.terminate()
            child.communicate(timeout=5)


def command(client, *args, expect_error=None):
    request = " ".join(map(str, args)) + "\n"
    client.commands.append(request)
    client.stdin.write(request)
    client.stdin.flush()
    effects = []
    while True:
        raw = client.stdout.readline()
        client.transcript.append(raw)
        line = raw.strip()
        if line.startswith("END ERR") and expect_error is not None:
            assert expect_error in line, line
            return None
        if not line or line.startswith(("END ERR", "ERROR", "CLOSED")):
            raise RuntimeError(line or "Pion driver exited before END")
        if line in ("END", "END OK"):
            return effects
        tag, _, value = line.partition(" ")
        if expect_error is not None:
            assert tag not in ("TX", "CONNECTED", "SIGN"), (expect_error, tag)
        effects.append((tag, value))


def assert_wasm_replay(args, transport, client):
    if not args.wasm:
        return
    with tempfile.NamedTemporaryFile(mode="w") as trace:
        trace.writelines(client.commands)
        trace.flush()
        wasm = subprocess.check_output(
            ["node", args.wasm_runtime, args.wasm, transport, trace.name], timeout=30,
        )
    expected = "".join(client.transcript).encode()
    if wasm != expected:
        expected_lines, wasm_lines = expected.splitlines(), wasm.splitlines()
        first = next((i for i, (a, b) in enumerate(zip(expected_lines, wasm_lines)) if a != b),
                     min(len(expected_lines), len(wasm_lines)))
        raise AssertionError(f"{transport} Wasm32 differs at line {first + 1}")
    print(f"Wasm32 {transport} reproduced all {len(client.commands)} live commands byte for byte")


def connect_loopback(port, server):
    deadline = time.monotonic() + 5
    while server.poll() is None and time.monotonic() < deadline:
        try:
            return socket.create_connection(("127.0.0.1", port), timeout=5)
        except ConnectionRefusedError:
            time.sleep(0.02)
    raise RuntimeError("OpenSSL did not listen on loopback")


def identity_args(args, identity):
    if identity is None:
        return ()
    name, scheme = identity
    return (args.certs / f"{name}.der").read_bytes().hex(), scheme


def sign(args, identity, effect):
    name, expected = identity
    scheme, token, content = effect.split()
    assert int(scheme) == expected, effect
    flags = ["-digest", "sha256"] if expected == 0x0403 else []
    # OpenSSL's one-shot signing path requires a seekable input.
    with tempfile.NamedTemporaryFile() as message:
        message.write(bytes.fromhex(content))
        message.flush()
        signature = subprocess.check_output(
            [args.openssl, "pkeyutl", "-sign", "-rawin",
             "-in", message.name, "-inkey", args.certs / f"{name}.key", *flags],
        )
    print(f"host signer scheme={expected:#06x} signature={len(signature)} B")
    return scheme, token, signature.hex()


def assert_strict_client_chain(args):
    with process(["stdbuf", "-oL", args.driver, "tcp"]) as client:
        root = (args.certs / "root.der").read_bytes().hex()
        # This extra certificate has an ML-DSA signature and a P-256 SPKI.
        classical_spki = (args.certs / "client-p256.der").read_bytes().hex()
        assert command(client, "INIT", "cnsa2", secrets.token_hex(32), secrets.token_hex(32),
                       secrets.token_hex(64), "-", root, int(time.time()), 0x1302,
                       secrets.token_hex(48), *identity_args(args, ("client-mldsa", 0x0906)),
                       classical_spki, expect_error="strict policy requires an ML-DSA-87 client certificate chain") is None
        print("TCP strict client rejected a non-leaf P-256 SPKI before ClientHello")
        assert_wasm_replay(args, "tcp", client)


def tcp(args, mode, group_name, group, identity=None, negative=None, pss_issuer=None,
        send_issuer=True, both_pss_families=False):
    with socket.socket() as reservation:
        reservation.bind(("127.0.0.1", 0))
        port = reservation.getsockname()[1]
    server_cmd = [
        args.openssl, "s_server", "-accept", f"127.0.0.1:{port}", "-tls1_3",
        "-groups", group_name, "-sigalgs", "mldsa87", "-ciphersuites",
        "TLS_AES_256_GCM_SHA384", "-cert", args.certs / "leaf.pem",
        "-key", args.certs / "leaf.key", "-no_ticket", "-quiet", "-rev", "-max_send_frag", "1200",
    ]
    if identity:
        client_scheme = "mldsa87" if identity[1] == 0x0906 else "ecdsa_secp256r1_sha256:mldsa87"
        ca = "root"
        if pss_issuer:
            ca = f"client-ca-{pss_issuer}"
            client_scheme = f"ecdsa_secp256r1_sha256:rsa_pss_{pss_issuer}_sha256"
            if both_pss_families:
                client_scheme += ":rsa_pss_pss_sha256" if pss_issuer == "rsae" else ":rsa_pss_rsae_sha256"
        server_cmd += ["-Verify", "2", "-verify_return_error", "-CAfile",
                       args.certs / f"{ca}.pem", "-client_sigalgs", client_scheme]
    with process(server_cmd) as server, process(["stdbuf", "-oL", args.driver, "tcp"]) as client:
        root_file = "other-root.der" if negative == "untrusted" else "root.der"
        root = (args.certs / root_file).read_bytes().hex()
        credential = identity_args(args, identity)
        if pss_issuer and send_issuer:
            credential = [*credential, (args.certs / f"client-ca-{pss_issuer}.der").read_bytes().hex()]
        command(client, "INIT", mode, secrets.token_hex(32), secrets.token_hex(32),
                secrets.token_hex(64), "-", root, int(time.time()), 0x1302,
                secrets.token_hex(48), *credential)
        with connect_loopback(port, server) as conn:
            def apply(effects):
                for tag, value in effects:
                    if tag == "TX":
                        conn.sendall(bytes.fromhex(value))
                    else:
                        yield tag, value

            list(apply(command(client, "START")))
            connected = False
            handshake_wire = bytearray()
            sign_count = 0
            expected_rejection = {
                "untrusted": "bad_certificate",
                "pss_issuer_required": "handshake_failure: no compatible client authentication credential",
            }.get(negative)
            while not connected:
                chunk = conn.recv(4096)
                if not chunk:
                    raise RuntimeError("OpenSSL closed during the handshake")
                handshake_wire.extend(chunk)
                result = command(client, "RECV", chunk.hex(),
                                 expect_error=expected_rejection)
                if result is None:
                    assert sign_count == 0
                    reason = ("untrusted server" if negative == "untrusted" else
                              "RSA-PSS leaf without issuer when only one family was offered")
                    print(f"TCP rejected {reason} with zero signer calls and zero client identity flight")
                    assert_wasm_replay(args, "tcp", client)
                    return
                if expected_rejection is not None:
                    continue
                effects = list(apply(result))
                for tag, value in effects:
                    if tag == "SIGN":
                        assert identity is not None
                        sign_count += 1
                        # SIGN must be the only handshake side effect before the reply.
                        assert effects == [("SIGN", value)], effects
                        scheme, token, signature = sign(args, identity, value)
                        if negative == "bad_signature":
                            assert command(client, "SIGN", scheme, token, "00", expect_error="decrypt_error") is None
                            print("TCP rejected bad signature with zero client identity flight")
                            assert_wasm_replay(args, "tcp", client)
                            return
                        assert command(client, "WRITE", "00", expect_error="invalid state") is None
                        assert command(client, "SIGN", scheme, token, signature, 2,
                                       expect_error="pending request") is None
                        wrong_scheme = 0x0403 if int(scheme) == 0x0906 else 0x0906
                        assert command(client, "SIGN", wrong_scheme, token, signature,
                                       expect_error="pending request") is None
                        effects.extend(apply(command(client, "SIGN", scheme, token, signature)))
                        assert command(client, "SIGN", scheme, token, signature,
                                       expect_error="no client signature pending") is None
                        print("TCP pending, wrong-generation, wrong-scheme and repeated results emitted no identity flight")
                    if tag == "CONNECTED":
                        assert value == f"{group} 0 {0x0906}", value
                        connected = True
            payload = b"post-quantum TLS\n"
            list(apply(command(client, "WRITE", payload.hex())))
            reply = b""
            while len(reply) < len(payload):
                chunk = conn.recv(4096)
                if not chunk:
                    raise RuntimeError("OpenSSL closed before the echo")
                for tag, value in apply(command(client, "RECV", chunk.hex())):
                    if tag == "APP":
                        reply += bytes.fromhex(value)
            assert reply == payload.rstrip(b"\n")[::-1] + b"\n", reply
            record_lengths = []
            offset = 0
            while offset + 5 <= len(handshake_wire):
                length = int.from_bytes(handshake_wire[offset + 3:offset + 5], "big")
                offset += 5 + length
                if offset <= len(handshake_wire):
                    record_lengths.append(length)
            assert len(record_lengths) > 6, record_lengths
            assert sign_count == (1 if identity else 0)
            print(f"TCP OpenSSL group={group:#06x} suite=0x1302 sig=0x0906 "
                  f"echo={len(reply)} B signer_calls={sign_count} records={record_lengths}")
            if pss_issuer:
                chain = "issuer included" if send_issuer else "leaf only, both families offered"
                print(f"TCP RSA-PSS client chain {pss_issuer}/SHA-256 ({chain}), P-256 CertificateVerify verified")
            assert_wasm_replay(args, "tcp", client)


def first_packet(packet):
    if packet[0] & 0x80 == 0:
        return "short", False
    kind = (packet[0] >> 4) & 3
    if kind != 0:
        return ("initial", "zero_rtt", "handshake", "retry")[kind], False
    # The Initial token-length varint follows both connection IDs.
    scid_length = 6 + packet[5]
    token_length = scid_length + 1 + packet[scid_length]
    width = 1 << (packet[token_length] >> 6)
    token = int.from_bytes(packet[token_length:token_length + width], "big")
    return "initial", (token & ((1 << (width * 8 - 2)) - 1)) != 0


def udp(args, mode, group, identity=None, retry=False):
    server_cmd = [
        args.quic_go, "-cert", args.certs / "leaf.pem",
        "-key", args.certs / "leaf.key", "-group", str(group),
    ]
    if identity:
        server_cmd += ["-client-ca", args.certs / "root.pem"]
    if retry:
        server_cmd += ["-retry"]
    with process(server_cmd) as server, process(["stdbuf", "-oL", args.driver, "quic"]) as client:
        port = int(server.stdout.readline())
        root = (args.certs / "root.der").read_bytes().hex()
        start = time.monotonic()
        deadline = start + 15
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as conn:
            conn.connect(("127.0.0.1", port))
            observed = {}
            stream = bytearray()
            sign_count = 0
            pre_tx = pre_rx = retry_count = 0
            validated = False

            def call(*words):
                nonlocal sign_count, pre_tx, validated
                now = int((time.monotonic() - start) * 1000)
                for tag, value in command(client, words[0], now, *words[1:]):
                    if tag == "TX":
                        packet = bytes.fromhex(value)
                        assert len(packet) <= 1200, len(packet)
                        packet_type, token = first_packet(packet)
                        if packet_type == "handshake" or token:
                            validated = True
                        if not validated:
                            pre_tx += len(packet)
                        conn.send(packet)
                    elif tag == "SIGN":
                        assert identity is not None
                        sign_count += 1
                        call("SIGN", *sign(args, identity, value))
                    elif tag == "STREAM":
                        stream_id, fin, *chunks = value.split(" ", 2)
                        assert stream_id == "0"
                        stream.extend(bytes.fromhex(chunks[0]) if chunks else b"")
                        observed["FIN"] = fin
                    else:
                        observed[tag] = value

            def advance():
                nonlocal pre_rx, retry_count
                if time.monotonic() >= deadline:
                    raise TimeoutError(f"QUIC timed out: {observed}")
                ready, _, _ = select.select([conn], [], [], 0.025)
                if ready:
                    packet = conn.recv(65535)
                    assert len(packet) <= 1200, len(packet)
                    if first_packet(packet)[0] == "retry":
                        retry_count += 1
                    if not validated:
                        pre_rx += len(packet)
                        assert pre_rx <= 3 * pre_tx, (pre_rx, pre_tx)
                    call("RX", packet.hex())
                else:
                    call("TICK")

            call("START", mode, root, secrets.token_hex(32), secrets.token_hex(32),
                 secrets.token_hex(64), secrets.token_hex(8), secrets.token_hex(8), 1200,
                 int(time.time()), secrets.token_hex(48), *identity_args(args, identity))
            while "CONFIRMED" not in observed:
                advance()
            assert observed["TLS"] == f"{group} pion-quic-test", observed
            assert observed["ALGORITHMS"] == f"{0x1302} {0x0906}", observed
            call("OPEN", "bidi")
            assert observed["OPEN"] == "0", observed
            call("WRITE", 0, 0, 2048, 1)
            assert observed["ACCEPTED"] == "2048", observed
            while observed.get("FIN") != "1":
                advance()
            assert stream == bytes((n * 31 + n // 257) % 256 for n in range(2048)), len(stream)
            server_state = server.stdout.readline().strip()
            assert server_state.endswith(f"verified_client_chains={1 if identity else 0}"), server_state
            assert sign_count == (1 if identity else 0)
            assert (retry_count > 0) == retry, retry_count
            spans = server.stdout.readline().strip()
            assert spans.startswith("CRYPTO "), spans
            print(server_state)
            print(spans)
            print(f"UDP pre-validation wire {pre_rx} B received / {pre_tx} B sent (budget {3 * pre_tx} B, Retry datagrams {retry_count})")
            print(f"UDP quic-go group={group:#06x} suite=0x1302 sig=0x0906 echo={len(stream)} B "
                  f"signer_calls={sign_count}")
            assert_wasm_replay(args, "quic", client)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--openssl", type=Path, required=True)
    parser.add_argument("--quic-go", type=Path, required=True)
    parser.add_argument("--driver", type=Path, required=True)
    parser.add_argument("--wasm", type=Path)
    parser.add_argument("--wasm-runtime", type=Path)
    parser.add_argument("--certs", type=Path, required=True)
    args = parser.parse_args()
    # Permit a relative path without depending on the caller's PATH.
    for name, value in vars(args).items():
        if value is not None:
            setattr(args, name, value.resolve())
    for mode, name, group in (("cnsa2", "MLKEM1024", 0x0202),
                              ("hybrid-pq", "SecP384r1MLKEM1024", 0x11ED)):
        tcp(args, mode, name, group)
        udp(args, mode, group)
        identity = ("client-mldsa", 0x0906) if mode == "cnsa2" else ("client-p256", 0x0403)
        tcp(args, mode, name, group, identity)
        udp(args, mode, group, identity, retry=True)
    for issuer in ("rsae", "pss"):
        tcp(args, "hybrid-pq", "SecP384r1MLKEM1024", 0x11ED,
            (f"client-p256-{issuer}", 0x0403), pss_issuer=issuer)
    for both in (True, False):
        tcp(args, "hybrid-pq", "SecP384r1MLKEM1024", 0x11ED, ("client-p256-rsae", 0x0403),
            negative=None if both else "pss_issuer_required", pss_issuer="rsae",
            send_issuer=False, both_pss_families=both)
    assert_strict_client_chain(args)
    for negative in ("untrusted", "bad_signature"):
        tcp(args, "cnsa2", "MLKEM1024", 0x0202, ("client-mldsa", 0x0906), negative)


if __name__ == "__main__":
    main()
