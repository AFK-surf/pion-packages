import Reps.Jwt
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.jwt.b64url_encode_val.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.jwt.b64url_encode_val x0) (Px.jwt.b64url_encode_val x0) (Ok .none .none H) := by
  unfold _root_.jwt.b64url_encode_val Px.jwt.b64url_encode_val; prefine
theorem _root_.Px.jwt.b64url_decode_byte.ref {H : Heap} {x0 : Aeneas.Std.U8}   :
    Refines Γ H (_root_.jwt.b64url_decode_byte x0) (Px.jwt.b64url_decode_byte x0) (Ok .none .none H) := by
  unfold _root_.jwt.b64url_decode_byte Px.jwt.b64url_decode_byte; prefine
theorem _root_.Px.jwt.base64url_encoded_len.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.jwt.base64url_encoded_len x0) (Px.jwt.base64url_encoded_len x0) (Ok .none .none H) := by
  unfold _root_.jwt.base64url_encoded_len Px.jwt.base64url_encoded_len; prefine
theorem _root_.Px.jwt.base64url_len_valid.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.jwt.base64url_len_valid x0) (Px.jwt.base64url_len_valid x0) (Ok .none .none H) := by
  unfold _root_.jwt.base64url_len_valid Px.jwt.base64url_len_valid; prefine
theorem _root_.Px.jwt.base64url_decoded_len.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.jwt.base64url_decoded_len x0) (Px.jwt.base64url_decoded_len x0) (Ok .none .none H) := by
  unfold _root_.jwt.base64url_decoded_len Px.jwt.base64url_decoded_len; prefine
theorem _root_.Px.jwt.sha256_rotr.ref {H : Heap} {x0 : Aeneas.Std.U32} {x1 : Aeneas.Std.U32}   :
    Refines Γ H (_root_.jwt.sha256_rotr x0 x1) (Px.jwt.sha256_rotr x0 x1) (Ok .none .none H) := by
  unfold _root_.jwt.sha256_rotr Px.jwt.sha256_rotr; prefine
theorem _root_.Px.jwt.constant_time_eq.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.jwt.constant_time_eq x0 x1) (Px.jwt.constant_time_eq y0 y1) (Ok .none .none H) := by
  unfold _root_.jwt.constant_time_eq Px.jwt.constant_time_eq; prefine
theorem _root_.Px.jwt.algorithm_equals.ref {H : Heap} {x0 : _root_.jwt.Algorithm} {x1 : _root_.jwt.Algorithm}   :
    Refines Γ H (_root_.jwt.algorithm_equals x0 x1) (Px.jwt.algorithm_equals x0 x1) (Ok .none .none H) := by
  unfold _root_.jwt.algorithm_equals Px.jwt.algorithm_equals; prefine
theorem _root_.Px.jwt.alg_in_allowlist.ref {H : Heap} {x0 : _root_.jwt.Algorithm} {F1 : Locs} {x1 : (Pion.Array _root_.jwt.Algorithm)} {y1 : _} (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.jwt.alg_in_allowlist x0 x1) (Px.jwt.alg_in_allowlist x0 y1) (Ok .none .none H) := by
  unfold _root_.jwt.alg_in_allowlist Px.jwt.alg_in_allowlist; prefine
theorem _root_.Px.jwt.check_verifier_alg.ref {H : Heap} {x0 : _root_.jwt.Algorithm} {x1 : _root_.jwt.Algorithm} {F2 : Locs} {x2 : (Pion.Array _root_.jwt.Algorithm)} {y2 : _} (h2 : H.rep F2 x2 y2)  :
    Refines Γ H (_root_.jwt.check_verifier_alg x0 x1 x2) (Px.jwt.check_verifier_alg x0 x1 y2) (Ok .none .none H) := by
  unfold _root_.jwt.check_verifier_alg Px.jwt.check_verifier_alg; prefine
theorem _root_.Px.jwt.saturating_add_nonneg.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.jwt.saturating_add_nonneg x0 x1) (Px.jwt.saturating_add_nonneg x0 x1) (Ok .none .none H) := by
  unfold _root_.jwt.saturating_add_nonneg Px.jwt.saturating_add_nonneg; prefine
theorem _root_.Px.jwt.saturating_sub_nonneg.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.jwt.saturating_sub_nonneg x0 x1) (Px.jwt.saturating_sub_nonneg x0 x1) (Ok .none .none H) := by
  unfold _root_.jwt.saturating_sub_nonneg Px.jwt.saturating_sub_nonneg; prefine
theorem _root_.Px.jwt.normalize_leeway.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.jwt.normalize_leeway x0) (Px.jwt.normalize_leeway x0) (Ok .none .none H) := by
  unfold _root_.jwt.normalize_leeway Px.jwt.normalize_leeway; prefine
theorem _root_.Px.jwt.is_expired.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64} {x2 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.jwt.is_expired x0 x1 x2) (Px.jwt.is_expired x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.jwt.is_expired Px.jwt.is_expired; prefine
theorem _root_.Px.jwt.is_immature.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64} {x2 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.jwt.is_immature x0 x1 x2) (Px.jwt.is_immature x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.jwt.is_immature Px.jwt.is_immature; prefine
theorem _root_.Px.jwt.is_alg_none_str.ref {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.jwt.is_alg_none_str x0) (Px.jwt.is_alg_none_str y0) (Ok .none .none H) := by
  unfold _root_.jwt.is_alg_none_str Px.jwt.is_alg_none_str; prefine
theorem _root_.Px.jwt.algorithm_from_str.ref {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.jwt.algorithm_from_str x0) (Px.jwt.algorithm_from_str y0) (Ok .none .none H) := by
  unfold _root_.jwt.algorithm_from_str Px.jwt.algorithm_from_str; prefine
end Ref
