import Tls13.Funs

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

end TlsProofs
