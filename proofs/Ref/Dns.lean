import Reps.Dns
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.dns.svc_header_truncated.eq_pure : Px.dns.svc_header_truncated = pure _root_.dns.svc_header_truncated := by
  first | rfl | (unfold Px.dns.svc_header_truncated _root_.dns.svc_header_truncated; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.dns.svc_key_invalid.eq_pure : Px.dns.svc_key_invalid = pure _root_.dns.svc_key_invalid := by
  first | rfl | (unfold Px.dns.svc_key_invalid _root_.dns.svc_key_invalid; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.dns.svc_key_order.eq_pure : Px.dns.svc_key_order = pure _root_.dns.svc_key_order := by
  first | rfl | (unfold Px.dns.svc_key_order _root_.dns.svc_key_order; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.dns.svc_value_truncated.eq_pure : Px.dns.svc_value_truncated = pure _root_.dns.svc_value_truncated := by
  first | rfl | (unfold Px.dns.svc_value_truncated _root_.dns.svc_value_truncated; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.dns.svc_params_ok.eq_pure : Px.dns.svc_params_ok = pure _root_.dns.svc_params_ok := by
  first | rfl | (unfold Px.dns.svc_params_ok _root_.dns.svc_params_ok; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.dns.unpack_header_qr.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.dns.unpack_header_qr x0) (Px.dns.unpack_header_qr x0) (Ok .none .none H) := by
  unfold _root_.dns.unpack_header_qr Px.dns.unpack_header_qr; prefine
theorem _root_.Px.dns.b64url_val.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.dns.b64url_val x0) (Px.dns.b64url_val x0) (Ok .none .none H) := by
  unfold _root_.dns.b64url_val Px.dns.b64url_val; prefine
theorem _root_.Px.dns.doq_wire_length_valid.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.dns.doq_wire_length_valid x0) (Px.dns.doq_wire_length_valid x0) (Ok .none .none H) := by
  unfold _root_.dns.doq_wire_length_valid Px.dns.doq_wire_length_valid; prefine
theorem _root_.Px.dns.doq_message_id_zero.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.dns.doq_message_id_zero x0 x1) (Px.dns.doq_message_id_zero x0 x1) (Ok .none .none H) := by
  unfold _root_.dns.doq_message_id_zero Px.dns.doq_message_id_zero; prefine
theorem _root_.Px.dns.is_u32.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.dns.is_u32 x0) (Px.dns.is_u32 x0) (Ok .none .none H) := by
  unfold _root_.dns.is_u32 Px.dns.is_u32; prefine
theorem _root_.Px.dns.pack_header_flags_hi.ref {H : Heap} {x0 : Bool} {x1 : Aeneas.Std.I32} {x2 : Bool} {x3 : Bool} {x4 : Bool}   :
    Refines Γ H (_root_.dns.pack_header_flags_hi x0 x1 x2 x3 x4) (Px.dns.pack_header_flags_hi x0 x1 x2 x3 x4) (Ok .none .none H) := by
  unfold _root_.dns.pack_header_flags_hi Px.dns.pack_header_flags_hi; prefine
theorem _root_.Px.dns.edns_pack_ttl.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Bool}   :
    Refines Γ H (_root_.dns.edns_pack_ttl x0 x1 x2) (Px.dns.edns_pack_ttl x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.dns.edns_pack_ttl Px.dns.edns_pack_ttl; prefine
theorem _root_.Px.dns.edns_ttl_ext_rcode.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.dns.edns_ttl_ext_rcode x0) (Px.dns.edns_ttl_ext_rcode x0) (Ok .none .none H) := by
  unfold _root_.dns.edns_ttl_ext_rcode Px.dns.edns_ttl_ext_rcode; prefine
theorem _root_.Px.dns.combine_extended_rcode.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.dns.combine_extended_rcode x0 x1) (Px.dns.combine_extended_rcode x0 x1) (Ok .none .none H) := by
  unfold _root_.dns.combine_extended_rcode Px.dns.combine_extended_rcode; prefine
theorem _root_.Px.dns.svc_key_recognized.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.dns.svc_key_recognized x0) (Px.dns.svc_key_recognized x0) (Ok .none .none H) := by
  unfold _root_.dns.svc_key_recognized Px.dns.svc_key_recognized; prefine
theorem _root_.Px.dns.min_ttl.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.dns.min_ttl x0 x1) (Px.dns.min_ttl x0 x1) (Ok .none .none H) := by
  unfold _root_.dns.min_ttl Px.dns.min_ttl; prefine
theorem _root_.Px.dns.hex_val.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.dns.hex_val x0) (Px.dns.hex_val x0) (Ok .none .none H) := by
  unfold _root_.dns.hex_val Px.dns.hex_val; prefine
theorem _root_.Px.dns.ascii_lower_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.dns.ascii_lower_byte x0) (Px.dns.ascii_lower_byte x0) (Ok .none .none H) := by
  unfold _root_.dns.ascii_lower_byte Px.dns.ascii_lower_byte; prefine
theorem _root_.Px.dns.svc_u16.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.dns.svc_u16 x0 x1) (Px.dns.svc_u16 y0 x1) (Ok .none .none H) := by
  unfold _root_.dns.svc_u16 Px.dns.svc_u16; prefine
theorem _root_.Px.dns.svc_param_end.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.dns.svc_param_end x0 x1 x2 x3) (Px.dns.svc_param_end y0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.dns.svc_param_end Px.dns.svc_param_end; prefine
theorem _root_.Px.dns.check_svc_params.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.dns.check_svc_params x0 x1 x2) (Px.dns.check_svc_params y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.dns.check_svc_params Px.dns.check_svc_params; prefine
end Ref
