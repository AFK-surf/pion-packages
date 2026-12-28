import Models.Noise
import Models.Wireguard

open Aeneas Aeneas.Std Result
open noise wireguard

namespace WireguardNoiseProofs

private theorem increment (n : U64) (h : n.val < 18446744073709551615) :
    n < Pion.U64.add n 1#u64 := by
  change n.val < (n.bv + 1#64).toNat
  rw [BitVec.toNat_add]
  change n.val < (n.val + 1) % 18446744073709551616
  rw [Nat.mod_eq_of_lt (by omega)]
  omega

theorem nonce_strict (n next : U64)
    (h : CipherState.next_nonce n = ok (some next)) : n < next := by
  by_cases bound : n = 18446744073709551615#u64
  · simp [CipherState.next_nonce, bound] at h
  · have hn : n.val ≠ 18446744073709551615 := by
      intro hv
      apply bound
      cases n
      congr
      exact BitVec.eq_of_toNat_eq hv
    have fits : n.val < 18446744073709551616 := n.bv.isLt
    have he : Pion.U64.add n 1#u64 = next := by
      simpa only [CipherState.next_nonce, ite_eq_right bound, Result.ok.injEq, Option.some.injEq] using h
    rw [← he]
    exact increment n (by omega)

theorem nonce_stops :
    CipherState.next_nonce 18446744073709551615#u64 = ok none := rfl

theorem counter_strict (n next : U64)
    (h : next_send_counter n = ok (some next)) : n < next := by
  by_cases bound : n.val < 18446744073709543423
  · have he : Pion.U64.add n 1#u64 = next := by
      simpa [next_send_counter, reject_after_messages, bound] using h
    rw [← he]
    exact increment n (by omega)
  · simp [next_send_counter, reject_after_messages, bound] at h

theorem counter_stops (n : U64) (h : 18446744073709543423#u64 ≤ n) :
    next_send_counter n = ok none := by
  change 18446744073709543423 ≤ n.val at h
  exact by simp [next_send_counter, reject_after_messages, Nat.not_lt.mpr h]

private def rank : HandshakeStep → Nat
  | .WriteInitiation | .ReadInitiation => 0
  | .WriteResponse | .ReadResponse => 1
  | .Complete => 2
  | .Split => 3

theorem handshake_progress (s next : HandshakeStep) (a : HandshakeAction)
    (h : advance_handshake s a = ok (some next)) : rank s < rank next := by
  cases s <;> cases a <;> simp [advance_handshake] at h <;> subst next <;> decide

theorem handshake_split_iff (s : HandshakeStep) (a : HandshakeAction) :
    advance_handshake s a = ok (some .Split) ↔ s = .Complete ∧ a = .Split := by
  cases s <;> cases a <;> simp [advance_handshake]

theorem handshake_split_terminal (a : HandshakeAction) :
    advance_handshake .Split a = ok none := by
  cases a <;> rfl

theorem responder_stage (hasNext : Bool) :
    rotation_sources .StageResponder hasNext = ok (some (.Current, .Empty, .Fresh)) := rfl

theorem responder_confirm :
    rotation_sources .ConfirmResponder true = ok (some (.Next, .Current, .Empty)) ∧
    rotation_sources .ConfirmResponder false = ok none := ⟨rfl, rfl⟩

theorem session_lifetime (created now : I64) :
    session_alive created now = ok true ↔
      0 ≤ created.val ∧ created.val ≤ now.val ∧ now.val - created.val < 180000 := by
  by_cases lo : 0 ≤ created.val
  · by_cases order : created.val ≤ now.val
    · have hi := now.hBounds
      have maxNow : now.val ≤ 9223372036854775807 := by
        change -(2 ^ (64 - 1) : Int) ≤ now.val ∧ now.val < 2 ^ (64 - 1) at hi
        norm_num at hi
        omega
      have diff : (Pion.I64.sub now created).val = now.val - created.val := by
        change (now.bv - created.bv).toInt = now.bv.toInt - created.bv.toInt
        rw [BitVec.toInt_sub]
        change (now.val - created.val).bmod 18446744073709551616 = _
        apply Int.bmod_eq_of_le <;> omega
      simp [session_alive, lo, order, -Pion.I64.sub, -I64.wrapping_sub_val_eq, diff]
    · simp [session_alive, lo, order]
  · simp [session_alive, lo]

end WireguardNoiseProofs
