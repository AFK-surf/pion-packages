#!/usr/bin/env bash
if [ -z "${BASH_VERSION:-}" ]; then
  exec bash "$0" "$@"
fi
set -euo pipefail

proofs=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$proofs/.." && pwd)
pionc=$(command -v "${PIONC:-pionc}")
pionc=$(cd "$(dirname "$pionc")" && pwd)/$(basename "$pionc")
pion_source=$(cd "${PION_SOURCE:?set PION_SOURCE to the pinned Pion checkout}" && pwd)
aeneas_source=$(cd "${AENEAS_SOURCE:?set AENEAS_SOURCE to the pinned Aeneas checkout}" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# Extract dependents before dependencies so that full libraries replace partial extracts.
packages=(wireguard noise disco huffman masque http3 quic tls13 hpke dns netstack mlkem_core mldsa65)
proof_libs=(WireguardNoiseProofs DiscoProofs QuicProofs NetstackProofs Http3Proofs MasqueProofs MlkemProofs Mldsa65Proofs HpkeProofs DnsProofs TlsProofs)
extracted=(Wireguard Noise Disco Netaddr Quic Netstack Huffman Http3 Masque MlkemCore Mldsa65 Hpke Dns Tls13)

mkdir -p "$work/.deps" "$work/.lake"
ln -s "$aeneas_source/backends/lean" "$work/.deps/aeneas"
cp -R "$pion_source/lean/PionLean" "$pion_source/lean/PionLean.lean" "$pion_source/lean/lake-manifest.json" "$work/"
cp "$proofs/lean-toolchain" "$proofs/lakefile.lean" "$work/"
proof_sources=()
for lib in "${proof_libs[@]}"; do
  cp -R "$proofs/$lib.lean" "$proofs/$lib" "$work/"
  proof_sources+=("$work/$lib.lean" "$work/$lib"/*.lean)
done

started=$SECONDS
# Disco also extracts the Netaddr definitions it uses.
for pkg in "${packages[@]}"; do
  "$pionc" extract-lean --pkg "$pkg" --out "$work" "$repo"
done
echo "Pion extraction took $((SECONDS - started))s"
cd "$work"

# Dependency modules are emitted only when reachable from a verified function.
for mod in Base64 Asn1 Crypto Sha3 Mlkem768; do
  if [[ -d $mod ]]; then extracted+=("$mod"); fi
done
externals=()
for mod in "${extracted[@]}"; do externals+=("$mod/FunsExternal.lean"); done
scan_status=0
grep -En '(^|[^[:alnum:]_])(sorry|admit|axiom|partial|partial_fixpoint|unsafe|native_decide|bv_decide)([^[:alnum:]_]|$)' \
    "${proof_sources[@]}" "${externals[@]}" || scan_status=$?
[[ $scan_status == 1 ]] || exit 1

if [[ -n ${LEAN_PACKAGES:-} ]]; then
  mkdir -p "$LEAN_PACKAGES"
  ln -s "$LEAN_PACKAGES" .lake/packages
fi
fetched=false
if [[ -z ${LEAN_PACKAGES:-} || ${LEAN_FETCH_CACHE:-false} == true ]]; then
  # Pull the Mathlib imports of Aeneas and their transitive dependencies.
  modules=()
  while IFS= read -r module; do modules+=("$module"); done < <(grep -RhE --include='*.lean' --exclude-dir=.lake '^((public |private )?import )(all )?Mathlib($|\.)' \
    "$aeneas_source/backends/lean" | sed -E 's/^(public |private )?import (all )?([A-Za-z0-9_.]+).*/\3/' | sort -u)
  lake exe cache get "${modules[@]}"
  fetched=true
fi

lake_args=()
if [[ ${LEAN_USE_PINNED_ARCHIVE:-false} == true ]]; then
  # The CI workflow verifies the upstream archive and pins its source and Lean version.
  # Select Lake's source-mtime check for those dependencies. This project is always fresh.
  find "$aeneas_source/backends/lean/.lake/build" -type f -exec touch {} +
  lake_args+=(--old)
fi
started=$SECONDS
lake "${lake_args[@]}" build "${proof_libs[@]}"
echo "Lake build took $((SECONDS - started))s"

if [[ $fetched == true && ${LEAN_TRIM_PACKAGES:-false} == true ]]; then
  # The cache executable and Mathlib's own tests are outside the proof build.
  for pkg in .lake/packages/*/; do
    rm -rf "$pkg.lake/build/bin" "${pkg}MathlibTest"
  done
fi

started=$SECONDS
python3 - <<'PYEOF'
from pathlib import Path
import re

required = {
    "TlsProofs": {
        "verify_policy_conjunction", "signer_follows_server_authentication",
        "signer_rejects_stale_generation", "signer_requires_pending_request",
        "signer_requires_binding", "grease_bijection_and_disjoint",
        "hello_snapshot_requires_opt_in", "hello_snapshot_cleared_after_retire",
        "hello_snapshot_requires_active_handshake", "hello_snapshot_iff",
        "ech_config_list_bounds", "ech_layout_bounds", "ech_rejection_is_final",
        "ech_acceptance_is_confirmed", "ech_retry_needs_second_confirmation",
        "ech_retry_configs_authenticated", "ech_rejected_never_connects",
        "ech_connect_requires_authentication", "ech_offer_connects_only_confirmed",
        "ech_padding_block", "ech_padding_hides_name",
    },
    "HpkeProofs": {
        "sequence_step", "sequence_stops", "sequence_unique", "nonce_injective",
        "labeled_input_exact", "labeled_input_bounded",
    },
    "DnsProofs": {"svc_params_bounds", "min_ttl_bounds", "recognized_keys", "doq_length_bounds", "doq_id_zero_spec"},
    "MlkemProofs": {"layout_768", "layout_1024", "layout_bounds", "select_candidate", "select_rejection"},
    "Mldsa65Proofs": {
        "reduce_once_spec", "canonical_spec", "centered_spec",
        "barrett_i64_exact", "fq_mul_spec", "dot5_reduce_spec",
        "power2round_exact", "decompose_exact", "use_make_hint_sound", "norm_violation_strict",
        "layout_65_bounds", "hint_step_canonical", "nonce_step_bound",
    },
    "WireguardNoiseProofs": set("""
        no_double_accept fresh_accept unmarked_accept replay_cap replay_age tai64n_transitive
        nonce_strict nonce_stops counter_strict counter_stops handshake_split_iff
        handshake_split_terminal responder_stage responder_confirm
    """.split()),
    "DiscoProofs": set("""
        pong_best_target pong_unprobed_source pong_payload_independent pong_missing_tx
        pong_consumes_tx pong_replay pong_derp_no_promotion cmm_requires_derp cmm_no_promotion
        ping_endpoint_accounting new_bounded step_bounded step_best_safety
    """.split()),
    "NetstackProofs": {"udp_source_exact", "udp_length_bounded", "udp_checksum_encoding"},
    "Http3Proofs": set("""
        field_section_bounds qpack_static_table_length static_index_valid settings_unique
        request_quarter_id_roundtrip quarter_id_stream_roundtrip request_quarter_id_invalid
        capsule_decoder_with_policy_inv capsule_decoder_new_inv
        capsule_take_step_spec capsule_take_capsules_spec
        capsule_feed_error_latching capsule_feed_finished_spec
        capsule_feed_bounds capsule_feed_split_equiv capsule_finish_spec
        capsule_feed_one_contract capsule_feed_one_matches_feed
    """.split()),
    "MasqueProofs": set("""
        udp_datagram_roundtrip udp_context0_roundtrip udp_context0_payload_overflow
        udp_datagram_context_overflow http3_datagram_quarter_id_overflow
        masque_decoder_inv_bounded masque_capsule_decoder_new_inv
        masque_capsule_feed_error_latching masque_capsule_feed_finished_spec
        masque_capsule_finish_spec masque_capsule_feed_bounds
        masque_capsule_causal_first_error_sticky masque_capsule_feed_split_equiv
    """.split()),
    "QuicProofs": set("""
        varint_len_minimal varint_len_overflow varint_roundtrip encode_varint_injective
        decode_packet_number_window encode_packet_number_spec packet_number_roundtrip
        handshake_level_types one_rtt_types handshake_level_frames decode_frames_for_level_sound
        grease_quic_bit_nonempty_rejected ungreased_fixed_bit_enforced
        reserved_bits_long reserved_bits_short remove_hp_mask_safe
        flow_credit_exact flow_credit_within flow_credit_antitone packet_lost_sound packet_threshold_lost
        rtt_initial_bounded rtt_sample_bounded loss_delay_bounded pto_bounded
        pto_closed_form pto_backoff_monotone
    """.split()),
}
declaration = re.compile(
    r"^[ \t]*(?:@\[[^\]]*\]\s*)*(?:protected\s+)?(?:theorem|lemma)\s+([\w.']+)",
    re.MULTILINE,
)
commands = [f"import {namespace}" for namespace in required]
for namespace, expected in required.items():
    files = [Path(f"{namespace}.lean"), *Path(namespace).rglob("*.lean")]
    names = {name for path in files for name in declaration.findall(path.read_text())}
    missing = expected - names
    if missing:
        raise SystemExit(f"Missing required theorems in {namespace}: {sorted(missing)}")
    commands.extend(f"#print axioms {namespace}.{name}" for name in sorted(names))

Path("CheckAxioms.lean").write_text("\n".join(commands) + "\n")
PYEOF
lake env lean CheckAxioms.lean | tee axioms.log
python3 - <<'PYEOF'
from pathlib import Path
import re

names = {line.removeprefix("#print axioms ")
         for line in Path("CheckAxioms.lean").read_text().splitlines()
         if line.startswith("#print axioms ")}
seen = set()
allowed = {"propext", "Classical.choice", "Quot.sound"}
for line in Path("axioms.log").read_text().splitlines():
    match = re.fullmatch(r"'([^']+)' (?:depends on axioms: \[(.*)\]|does not depend on any axioms)", line)
    if match is None:
        raise SystemExit(f"Unexpected axiom report: {line}")
    name, dependencies = match.groups()
    unexpected = set(dependencies.split(", ") if dependencies else ()) - allowed
    if unexpected:
        raise SystemExit(f"{name} depends on {sorted(unexpected)}")
    seen.add(name)
if names != seen:
    raise SystemExit(f"Axiom audit coverage mismatch: {sorted(names ^ seen)}")
print(f"Axiom audit passed for {len(seen)} theorems.")
PYEOF
echo "Axiom audit took $((SECONDS - started))s"
