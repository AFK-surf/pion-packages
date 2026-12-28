import Reps.Mldsa65
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.mldsa65.q.eq_pure : Px.mldsa65.q = pure _root_.mldsa65.q := by
  first | rfl | (unfold Px.mldsa65.q _root_.mldsa65.q; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.mldsa65.gamma2.eq_pure : Px.mldsa65.gamma2 = pure _root_.mldsa65.gamma2 := by
  first | rfl | (unfold Px.mldsa65.gamma2 _root_.mldsa65.gamma2; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.mldsa65.rho_bytes.eq_pure : Px.mldsa65.rho_bytes = pure _root_.mldsa65.rho_bytes := by
  first | rfl | (unfold Px.mldsa65.rho_bytes _root_.mldsa65.rho_bytes; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.mldsa65.t1_bits.eq_pure : Px.mldsa65.t1_bits = pure _root_.mldsa65.t1_bits := by
  first | rfl | (unfold Px.mldsa65.t1_bits _root_.mldsa65.t1_bits; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.mldsa65.t1_poly_bytes.ref {H : Heap}    :
    Refines Γ H (_root_.mldsa65.t1_poly_bytes) (Px.mldsa65.t1_poly_bytes) (Ok .none .none H) := by
  unfold _root_.mldsa65.t1_poly_bytes Px.mldsa65.t1_poly_bytes; prefine
theorem _root_.Px.mldsa65.k.eq_pure : Px.mldsa65.k = pure _root_.mldsa65.k := by
  first | rfl | (unfold Px.mldsa65.k _root_.mldsa65.k; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.mldsa65.pk_t1_len.ref {H : Heap}    :
    Refines Γ H (_root_.mldsa65.pk_t1_len) (Px.mldsa65.pk_t1_len) (Ok .none .none H) := by
  unfold _root_.mldsa65.pk_t1_len Px.mldsa65.pk_t1_len; prefine
theorem _root_.Px.mldsa65.public_key_bytes.ref {H : Heap}    :
    Refines Γ H (_root_.mldsa65.public_key_bytes) (Px.mldsa65.public_key_bytes) (Ok .none .none H) := by
  unfold _root_.mldsa65.public_key_bytes Px.mldsa65.public_key_bytes; prefine
theorem _root_.Px.mldsa65.sk_key_offset.ref {H : Heap}    :
    Refines Γ H (_root_.mldsa65.sk_key_offset) (Px.mldsa65.sk_key_offset) (Ok .none .none H) := by
  unfold _root_.mldsa65.sk_key_offset Px.mldsa65.sk_key_offset; prefine
theorem _root_.Px.mldsa65.sk_tr_offset.ref {H : Heap}    :
    Refines Γ H (_root_.mldsa65.sk_tr_offset) (Px.mldsa65.sk_tr_offset) (Ok .none .none H) := by
  unfold _root_.mldsa65.sk_tr_offset Px.mldsa65.sk_tr_offset; prefine
theorem _root_.Px.mldsa65.digest_bytes.eq_pure : Px.mldsa65.digest_bytes = pure _root_.mldsa65.digest_bytes := by
  first | rfl | (unfold Px.mldsa65.digest_bytes _root_.mldsa65.digest_bytes; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.mldsa65.sk_s1_offset.ref {H : Heap}    :
    Refines Γ H (_root_.mldsa65.sk_s1_offset) (Px.mldsa65.sk_s1_offset) (Ok .none .none H) := by
  unfold _root_.mldsa65.sk_s1_offset Px.mldsa65.sk_s1_offset; prefine
theorem _root_.Px.mldsa65.small_bits.eq_pure : Px.mldsa65.small_bits = pure _root_.mldsa65.small_bits := by
  first | rfl | (unfold Px.mldsa65.small_bits _root_.mldsa65.small_bits; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.mldsa65.small_poly_bytes.ref {H : Heap}    :
    Refines Γ H (_root_.mldsa65.small_poly_bytes) (Px.mldsa65.small_poly_bytes) (Ok .none .none H) := by
  unfold _root_.mldsa65.small_poly_bytes Px.mldsa65.small_poly_bytes; prefine
theorem _root_.Px.mldsa65.l.eq_pure : Px.mldsa65.l = pure _root_.mldsa65.l := by
  first | rfl | (unfold Px.mldsa65.l _root_.mldsa65.l; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.mldsa65.sk_s2_offset.ref {H : Heap}    :
    Refines Γ H (_root_.mldsa65.sk_s2_offset) (Px.mldsa65.sk_s2_offset) (Ok .none .none H) := by
  unfold _root_.mldsa65.sk_s2_offset Px.mldsa65.sk_s2_offset; prefine
theorem _root_.Px.mldsa65.sk_t0_offset.ref {H : Heap}    :
    Refines Γ H (_root_.mldsa65.sk_t0_offset) (Px.mldsa65.sk_t0_offset) (Ok .none .none H) := by
  unfold _root_.mldsa65.sk_t0_offset Px.mldsa65.sk_t0_offset; prefine
theorem _root_.Px.mldsa65.d.eq_pure : Px.mldsa65.d = pure _root_.mldsa65.d := by
  first | rfl | (unfold Px.mldsa65.d _root_.mldsa65.d; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.mldsa65.t0_poly_bytes.ref {H : Heap}    :
    Refines Γ H (_root_.mldsa65.t0_poly_bytes) (Px.mldsa65.t0_poly_bytes) (Ok .none .none H) := by
  unfold _root_.mldsa65.t0_poly_bytes Px.mldsa65.t0_poly_bytes; prefine
theorem _root_.Px.mldsa65.secret_key_bytes.ref {H : Heap}    :
    Refines Γ H (_root_.mldsa65.secret_key_bytes) (Px.mldsa65.secret_key_bytes) (Ok .none .none H) := by
  unfold _root_.mldsa65.secret_key_bytes Px.mldsa65.secret_key_bytes; prefine
theorem _root_.Px.mldsa65.lambda.eq_pure : Px.mldsa65.lambda = pure _root_.mldsa65.lambda := by
  first | rfl | (unfold Px.mldsa65.lambda _root_.mldsa65.lambda; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.mldsa65.z_bits.eq_pure : Px.mldsa65.z_bits = pure _root_.mldsa65.z_bits := by
  first | rfl | (unfold Px.mldsa65.z_bits _root_.mldsa65.z_bits; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.mldsa65.z_poly_bytes.ref {H : Heap}    :
    Refines Γ H (_root_.mldsa65.z_poly_bytes) (Px.mldsa65.z_poly_bytes) (Ok .none .none H) := by
  unfold _root_.mldsa65.z_poly_bytes Px.mldsa65.z_poly_bytes; prefine
theorem _root_.Px.mldsa65.sig_z_len.ref {H : Heap}    :
    Refines Γ H (_root_.mldsa65.sig_z_len) (Px.mldsa65.sig_z_len) (Ok .none .none H) := by
  unfold _root_.mldsa65.sig_z_len Px.mldsa65.sig_z_len; prefine
theorem _root_.Px.mldsa65.omega.eq_pure : Px.mldsa65.omega = pure _root_.mldsa65.omega := by
  first | rfl | (unfold Px.mldsa65.omega _root_.mldsa65.omega; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.mldsa65.hint_len.ref {H : Heap}    :
    Refines Γ H (_root_.mldsa65.hint_len) (Px.mldsa65.hint_len) (Ok .none .none H) := by
  unfold _root_.mldsa65.hint_len Px.mldsa65.hint_len; prefine
theorem _root_.Px.mldsa65.n.eq_pure : Px.mldsa65.n = pure _root_.mldsa65.n := by
  first | rfl | (unfold Px.mldsa65.n _root_.mldsa65.n; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.mldsa65.reduce_once.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mldsa65.reduce_once x0) (Px.mldsa65.reduce_once x0) (Ok .none .none H) := by
  unfold _root_.mldsa65.reduce_once Px.mldsa65.reduce_once; prefine
theorem _root_.Px.mldsa65.canonical.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mldsa65.canonical x0) (Px.mldsa65.canonical x0) (Ok .none .none H) := by
  unfold _root_.mldsa65.canonical Px.mldsa65.canonical; prefine
theorem _root_.Px.mldsa65.centered.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mldsa65.centered x0) (Px.mldsa65.centered x0) (Ok .none .none H) := by
  unfold _root_.mldsa65.centered Px.mldsa65.centered; prefine
theorem _root_.Px.mldsa65.barrett_i64.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.mldsa65.barrett_i64 x0) (Px.mldsa65.barrett_i64 x0) (Ok .none .none H) := by
  unfold _root_.mldsa65.barrett_i64 Px.mldsa65.barrett_i64; prefine
theorem _root_.Px.mldsa65.fq_mul.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mldsa65.fq_mul x0 x1) (Px.mldsa65.fq_mul x0 x1) (Ok .none .none H) := by
  unfold _root_.mldsa65.fq_mul Px.mldsa65.fq_mul; prefine
theorem _root_.Px.mldsa65.dot5_reduce.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32} {x4 : Aeneas.Std.I32} {x5 : Aeneas.Std.I32} {x6 : Aeneas.Std.I32} {x7 : Aeneas.Std.I32} {x8 : Aeneas.Std.I32} {x9 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mldsa65.dot5_reduce x0 x1 x2 x3 x4 x5 x6 x7 x8 x9) (Px.mldsa65.dot5_reduce x0 x1 x2 x3 x4 x5 x6 x7 x8 x9) (Ok .none .none H) := by
  unfold _root_.mldsa65.dot5_reduce Px.mldsa65.dot5_reduce; prefine
theorem _root_.Px.mldsa65.power2round_hi.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mldsa65.power2round_hi x0) (Px.mldsa65.power2round_hi x0) (Ok .none .none H) := by
  unfold _root_.mldsa65.power2round_hi Px.mldsa65.power2round_hi; prefine
theorem _root_.Px.mldsa65.power2round_lo.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mldsa65.power2round_lo x0 x1) (Px.mldsa65.power2round_lo x0 x1) (Ok .none .none H) := by
  unfold _root_.mldsa65.power2round_lo Px.mldsa65.power2round_lo; prefine
theorem _root_.Px.mldsa65.high_unwrapped.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mldsa65.high_unwrapped x0) (Px.mldsa65.high_unwrapped x0) (Ok .none .none H) := by
  unfold _root_.mldsa65.high_unwrapped Px.mldsa65.high_unwrapped; prefine
theorem _root_.Px.mldsa65.high_bits.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mldsa65.high_bits x0) (Px.mldsa65.high_bits x0) (Ok .none .none H) := by
  unfold _root_.mldsa65.high_bits Px.mldsa65.high_bits; prefine
theorem _root_.Px.mldsa65.low_bits.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mldsa65.low_bits x0 x1) (Px.mldsa65.low_bits x0 x1) (Ok .none .none H) := by
  unfold _root_.mldsa65.low_bits Px.mldsa65.low_bits; prefine
theorem _root_.Px.mldsa65.make_hint_bit.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mldsa65.make_hint_bit x0 x1) (Px.mldsa65.make_hint_bit x0 x1) (Ok .none .none H) := by
  unfold _root_.mldsa65.make_hint_bit Px.mldsa65.make_hint_bit; prefine
theorem _root_.Px.mldsa65.use_hint_coeff.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mldsa65.use_hint_coeff x0 x1) (Px.mldsa65.use_hint_coeff x0 x1) (Ok .none .none H) := by
  unfold _root_.mldsa65.use_hint_coeff Px.mldsa65.use_hint_coeff; prefine
theorem _root_.Px.mldsa65.norm_violation.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mldsa65.norm_violation x0 x1) (Px.mldsa65.norm_violation x0 x1) (Ok .none .none H) := by
  unfold _root_.mldsa65.norm_violation Px.mldsa65.norm_violation; prefine
theorem _root_.Px.mldsa65.mldsa65_pk_layout.ref {H : Heap}    :
    Refines Γ H (_root_.mldsa65.mldsa65_pk_layout) (Px.mldsa65.mldsa65_pk_layout) (Ok .none .none H) := by
  unfold _root_.mldsa65.mldsa65_pk_layout Px.mldsa65.mldsa65_pk_layout; prefine
theorem _root_.Px.mldsa65.mldsa65_sk_layout.ref {H : Heap}    :
    Refines Γ H (_root_.mldsa65.mldsa65_sk_layout) (Px.mldsa65.mldsa65_sk_layout) (Ok .none .none H) := by
  unfold _root_.mldsa65.mldsa65_sk_layout Px.mldsa65.mldsa65_sk_layout; prefine
theorem _root_.Px.mldsa65.challenge_bytes.init.ref {H : Heap} :
    Refines Γ H (_root_.mldsa65.challenge_bytes) (Px.mldsa65.challenge_bytes.init) (Ok .none .none H) := by
  unfold _root_.mldsa65.challenge_bytes Px.mldsa65.challenge_bytes.init; prefine
theorem _root_.Px.mldsa65.hint_offset.init.ref {H : Heap} {c0 : Aeneas.Std.I32} (a0 : H.at Aeneas.Std.I32 Px.mldsa65.challenge_bytes c0) (e0 : _root_.mldsa65.challenge_bytes = .ok c0) :
    Refines Γ H (_root_.mldsa65.hint_offset) (Px.mldsa65.hint_offset.init) (Ok .none .none H) := by
  unfold _root_.mldsa65.hint_offset Px.mldsa65.hint_offset.init; simp only [e0]; prefine
theorem _root_.Px.mldsa65.signature_bytes.init.ref {H : Heap} {c1 : Aeneas.Std.I32} (a1 : H.at Aeneas.Std.I32 Px.mldsa65.hint_offset c1) (e1 : _root_.mldsa65.hint_offset = .ok c1) :
    Refines Γ H (_root_.mldsa65.signature_bytes) (Px.mldsa65.signature_bytes.init) (Ok .none .none H) := by
  unfold _root_.mldsa65.signature_bytes Px.mldsa65.signature_bytes.init; simp only [e1]; prefine
theorem _root_.Px.mldsa65.mldsa65_sig_layout.ref {H : Heap}   {c0 c1 c2 : Aeneas.Std.I32} (a0 : H.at Aeneas.Std.I32 Px.mldsa65.challenge_bytes c0) (a1 : H.at Aeneas.Std.I32 Px.mldsa65.hint_offset c1) (a2 : H.at Aeneas.Std.I32 Px.mldsa65.signature_bytes c2) (e0 : _root_.mldsa65.challenge_bytes = .ok c0) (e1 : _root_.mldsa65.hint_offset = .ok c1) (e2 : _root_.mldsa65.signature_bytes = .ok c2) :
    Refines Γ H (_root_.mldsa65.mldsa65_sig_layout) (Px.mldsa65.mldsa65_sig_layout) (Ok .none .none H) := by
  unfold _root_.mldsa65.mldsa65_sig_layout Px.mldsa65.mldsa65_sig_layout; simp only [e0, e1, e2]; prefine
theorem _root_.Px.mldsa65.hint_index_step_valid.ref {H : Heap} {x0 : Bool} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32} {x4 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mldsa65.hint_index_step_valid x0 x1 x2 x3 x4) (Px.mldsa65.hint_index_step_valid x0 x1 x2 x3 x4) (Ok .none .none H) := by
  unfold _root_.mldsa65.hint_index_step_valid Px.mldsa65.hint_index_step_valid; prefine
theorem _root_.Px.mldsa65.nonce_step_valid.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mldsa65.nonce_step_valid x0 x1) (Px.mldsa65.nonce_step_valid x0 x1) (Ok .none .none H) := by
  unfold _root_.mldsa65.nonce_step_valid Px.mldsa65.nonce_step_valid; prefine
end Ref
