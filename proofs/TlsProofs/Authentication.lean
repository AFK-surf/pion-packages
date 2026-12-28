import Models.Tls13
import PionLean.Lemmas

open Aeneas Aeneas.Std Result tls13

namespace TlsProofs

theorem verify_policy_conjunction (required verified pins : Bool) :
    verify_policy_accepts required verified pins = ok true ↔
      pins = true ∧ (required = true → verified = true) := by
  cases required <;> cases verified <;> cases pins <;> simp [verify_policy_accepts]

theorem signer_follows_server_authentication (chain cv finished : Bool) :
    allow_client_sign chain cv finished = ok true ↔
      chain = true ∧ cv = true ∧ finished = true := by
  cases chain <;> cases cv <;> cases finished <;> simp [allow_client_sign]

theorem signer_rejects_stale_generation (waiting credential scheme token : Bool) :
    allow_signature_result waiting false credential scheme token = ok false := by
  cases waiting <;> rfl

theorem signer_requires_pending_request (generation credential scheme token : Bool) :
    allow_signature_result false generation credential scheme token = ok false := by
  rfl

theorem signer_requires_binding (waiting generation credential scheme token : Bool) :
    allow_signature_result waiting generation credential scheme token = ok true ↔
      waiting = true ∧ generation = true ∧ credential = true ∧ scheme = true ∧ token = true := by
  cases waiting <;> cases generation <;> cases credential <;> cases scheme <;> cases token <;> simp [allow_signature_result]

theorem hello_snapshot_requires_opt_in (in_handshake retired : Bool) :
    allow_hello_snapshot false in_handshake retired = ok false := by
  rfl

theorem hello_snapshot_cleared_after_retire (capture in_handshake : Bool) :
    allow_hello_snapshot capture in_handshake true = ok false := by
  cases capture <;> cases in_handshake <;> rfl

theorem hello_snapshot_requires_active_handshake (capture retired : Bool) :
    allow_hello_snapshot capture false retired = ok false := by
  cases capture <;> rfl

theorem hello_snapshot_iff (capture in_handshake retired : Bool) :
    allow_hello_snapshot capture in_handshake retired = ok true ↔
      capture = true ∧ in_handshake = true ∧ retired = false := by
  cases capture <;> cases in_handshake <;> cases retired <;> simp [allow_hello_snapshot]

private def greaseNibbles : List I32 :=
  [0#i32, 1#i32, 2#i32, 3#i32, 4#i32, 5#i32, 6#i32, 7#i32,
   8#i32, 9#i32, 10#i32, 11#i32, 12#i32, 13#i32, 14#i32, 15#i32]

private def greaseValues : List I32 :=
  [0x0A0A#i32, 0x1A1A#i32, 0x2A2A#i32, 0x3A3A#i32,
   0x4A4A#i32, 0x5A5A#i32, 0x6A6A#i32, 0x7A7A#i32,
   0x8A8A#i32, 0x9A9A#i32, 0xAAAA#i32, 0xBABA#i32,
   0xCACA#i32, 0xDADA#i32, 0xEAEA#i32, 0xFAFA#i32]

private def tls13RealCodePoints : List I32 :=
  [0x1301#i32, 0x1302#i32, 0x1303#i32,
   0x0304#i32, 0x0303#i32,
   0x0017#i32, 0x0018#i32, 0x001D#i32, 0x0202#i32, 0x11EC#i32, 0x11ED#i32,
   0x0403#i32, 0x0503#i32, 0x0804#i32, 0x0805#i32, 0x0806#i32, 0x0807#i32,
   0x0401#i32, 0x0501#i32, 0x0601#i32, 0x0906#i32,
   0#i32, 5#i32, 10#i32, 11#i32, 13#i32, 16#i32, 18#i32, 21#i32, 23#i32, 27#i32, 28#i32,
   35#i32, 41#i32, 42#i32, 43#i32, 44#i32, 45#i32, 50#i32, 51#i32, 0x0039#i32,
   0x4469#i32, 0x44CD#i32, 0xFD00#i32, 0xFE0D#i32, 0xFF01#i32]

private theorem shl4_ok (x : I32) :
    Pion.I32.shl x 4#i32 = ok ⟨x.bv <<< 4⟩ := by
  rw [Pion.I32.shl_if]
  simp only [show (4#i32 : I32).val = 4 by rfl, Int.reduceLE, Int.reduceLT, and_self, ite_true]
  rfl

private theorem shl8_ok (x : I32) :
    Pion.I32.shl x 8#i32 = ok ⟨x.bv <<< 8⟩ := by
  rw [Pion.I32.shl_if]
  simp only [show (8#i32 : I32).val = 8 by rfl, Int.reduceLE, Int.reduceLT, and_self, ite_true]
  rfl

private theorem shr8_ok (x : I32) :
    Pion.I32.shr x 8#i32 = ok ⟨x.bv.sshiftRight 8⟩ := by
  rw [Pion.I32.shr_if]
  simp only [show (8#i32 : I32).val = 8 by rfl, Int.reduceLE, Int.reduceLT, and_self, ite_true]
  rfl

private theorem grease_from_nibble_ok (n expected : I32)
    (h : Pion.I32.bor ⟨(Pion.I32.bor ⟨(Pion.I32.band n 15#i32).bv <<< 4⟩ 10#i32).bv <<< 8⟩
           (Pion.I32.bor ⟨(Pion.I32.band n 15#i32).bv <<< 4⟩ 10#i32) = expected) :
    grease_from_nibble n = ok expected := by
  unfold grease_from_nibble
  simp only [shl4_ok, shl8_ok, bind_ok]
  exact congrArg ok h

private theorem is_grease_value_eq (v : I32) (b : Bool)
    (h : (if (((Decidable.decide (v >= 0#i32)) && (Decidable.decide (v <= 65535#i32))) &&
              ((Pion.I32.band v 3855#i32) == 2570#i32)) then
            ((Pion.I32.band ⟨v.bv.sshiftRight 8⟩ 255#i32) == (Pion.I32.band v 255#i32))
          else false) = b) :
    is_grease_value v = ok b := by
  unfold is_grease_value
  split
  · rename_i hc
    rw [shr8_ok, bind_ok]
    simp only [hc, ite_true] at h
    exact congrArg ok h
  · rename_i hc
    simp only [hc] at h
    exact congrArg ok h

theorem grease_bijection_and_disjoint :
    (greaseNibbles.map grease_from_nibble = greaseValues.map ok) ∧
    greaseValues.Nodup ∧
    (∀ v ∈ greaseValues, is_grease_value v = ok true) ∧
    (∀ v ∈ tls13RealCodePoints, is_grease_value v = ok false ∧ v ∉ greaseValues) := by
  refine ⟨?_, by decide, ?_, ?_⟩
  · simp only [greaseNibbles, greaseValues, List.map, List.cons.injEq, and_true]
    refine ⟨grease_from_nibble_ok _ _ (by decide), grease_from_nibble_ok _ _ (by decide),
      grease_from_nibble_ok _ _ (by decide), grease_from_nibble_ok _ _ (by decide),
      grease_from_nibble_ok _ _ (by decide), grease_from_nibble_ok _ _ (by decide),
      grease_from_nibble_ok _ _ (by decide), grease_from_nibble_ok _ _ (by decide),
      grease_from_nibble_ok _ _ (by decide), grease_from_nibble_ok _ _ (by decide),
      grease_from_nibble_ok _ _ (by decide), grease_from_nibble_ok _ _ (by decide),
      grease_from_nibble_ok _ _ (by decide), grease_from_nibble_ok _ _ (by decide),
      grease_from_nibble_ok _ _ (by decide), grease_from_nibble_ok _ _ (by decide)⟩
  · intro v hv
    simp only [greaseValues, List.mem_cons, List.not_mem_nil, or_false] at hv
    rcases hv with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl |
      rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> exact is_grease_value_eq _ true (by decide)
  · intro v hv
    simp only [tls13RealCodePoints, List.mem_cons, List.not_mem_nil, or_false] at hv
    rcases hv with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl |
      rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl |
      rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl |
      rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl |
      rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> exact ⟨is_grease_value_eq _ false (by decide), by decide⟩

end TlsProofs
