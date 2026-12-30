import Reps.Tls13
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.tls13.grease_from_nibble.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.tls13.grease_from_nibble x0) (Px.tls13.grease_from_nibble x0) (Ok .none .none H) := by
  unfold _root_.tls13.grease_from_nibble Px.tls13.grease_from_nibble; prefine
theorem _root_.Px.tls13.is_grease_value.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.tls13.is_grease_value x0) (Px.tls13.is_grease_value x0) (Ok .none .none H) := by
  unfold _root_.tls13.is_grease_value Px.tls13.is_grease_value; prefine
theorem _root_.Px.tls13.allow_client_sign.ref {H : Heap} {x0 : Bool} {x1 : Bool} {x2 : Bool}   :
    Refines Γ H (_root_.tls13.allow_client_sign x0 x1 x2) (Px.tls13.allow_client_sign x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.tls13.allow_client_sign Px.tls13.allow_client_sign; prefine
theorem _root_.Px.tls13.allow_signature_result.ref {H : Heap} {x0 : Bool} {x1 : Bool} {x2 : Bool} {x3 : Bool} {x4 : Bool}   :
    Refines Γ H (_root_.tls13.allow_signature_result x0 x1 x2 x3 x4) (Px.tls13.allow_signature_result x0 x1 x2 x3 x4) (Ok .none .none H) := by
  unfold _root_.tls13.allow_signature_result Px.tls13.allow_signature_result; prefine
theorem _root_.Px.tls13.vec16_end.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.tls13.vec16_end x0 x1 x2 x3) (Px.tls13.vec16_end y0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.tls13.vec16_end Px.tls13.vec16_end; prefine
theorem _root_.Px.tls13.entry_end.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.tls13.entry_end x0 x1 x2) (Px.tls13.entry_end y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.tls13.entry_end Px.tls13.entry_end; prefine
theorem _root_.Px.tls13.entries_ok.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.tls13.entries_ok x0 x1 x2) (Px.tls13.entries_ok y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.tls13.entries_ok Px.tls13.entries_ok; prefine
theorem _root_.Px.tls13.ech_config_list_ok.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.tls13.ech_config_list_ok x0) (Px.tls13.ech_config_list_ok y0) (Ok .none .none H) := by
  unfold _root_.tls13.ech_config_list_ok Px.tls13.ech_config_list_ok; prefine
theorem _root_.Px.tls13.ech_layout.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.tls13.ech_layout x0 x1 x2) (Px.tls13.ech_layout y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.tls13.ech_layout Px.tls13.ech_layout; prefine
theorem _root_.Px.tls13.ech_after_hello.ref {H : Heap} {x0 : _root_.tls13.EchStatus} {x1 : Bool} {x2 : Bool}   :
    Refines Γ H (_root_.tls13.ech_after_hello x0 x1 x2) (Px.tls13.ech_after_hello x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.tls13.ech_after_hello Px.tls13.ech_after_hello; prefine
theorem _root_.Px.tls13.ech_outcome.ref {H : Heap} {x0 : _root_.tls13.EchStatus} {x1 : Bool} {x2 : Bool} {x3 : Bool}   :
    Refines Γ H (_root_.tls13.ech_outcome x0 x1 x2 x3) (Px.tls13.ech_outcome x0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.tls13.ech_outcome Px.tls13.ech_outcome; prefine
theorem _root_.Px.tls13.ech_padding_len.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.tls13.ech_padding_len x0 x1 x2) (Px.tls13.ech_padding_len x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.tls13.ech_padding_len Px.tls13.ech_padding_len; prefine
theorem _root_.Px.tls13.allow_hello_snapshot.ref {H : Heap} {x0 : Bool} {x1 : Bool} {x2 : Bool}   :
    Refines Γ H (_root_.tls13.allow_hello_snapshot x0 x1 x2) (Px.tls13.allow_hello_snapshot x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.tls13.allow_hello_snapshot Px.tls13.allow_hello_snapshot; prefine
theorem _root_.Px.tls13.verify_policy_accepts.ref {H : Heap} {x0 : Bool} {x1 : Bool} {x2 : Bool}   :
    Refines Γ H (_root_.tls13.verify_policy_accepts x0 x1 x2) (Px.tls13.verify_policy_accepts x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.tls13.verify_policy_accepts Px.tls13.verify_policy_accepts; prefine
theorem _root_.Px.tls13.quic_crypto_error_code.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.tls13.quic_crypto_error_code x0) (Px.tls13.quic_crypto_error_code x0) (Ok .none .none H) := by
  unfold _root_.tls13.quic_crypto_error_code Px.tls13.quic_crypto_error_code; prefine
theorem _root_.Px.tls13.record_header_alert.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Bool}   :
    Refines Γ H (_root_.tls13.record_header_alert x0 x1 x2 x3) (Px.tls13.record_header_alert x0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.tls13.record_header_alert Px.tls13.record_header_alert; prefine
theorem _root_.Px.tls13.record_total_len.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.tls13.record_total_len x0 x1 x2) (Px.tls13.record_total_len x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.tls13.record_total_len Px.tls13.record_total_len; prefine
theorem _root_.Px.tls13.u24_value.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.tls13.u24_value x0 x1 x2) (Px.tls13.u24_value x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.tls13.u24_value Px.tls13.u24_value; prefine
theorem _root_.Px.tls13.handshake_frame_len.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.tls13.handshake_frame_len x0 x1 x2) (Px.tls13.handshake_frame_len x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.tls13.handshake_frame_len Px.tls13.handshake_frame_len; prefine
theorem _root_.Px.tls13.seq_next.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.tls13.seq_next x0) (Px.tls13.seq_next x0) (Ok .none .none H) := by
  unfold _root_.tls13.seq_next Px.tls13.seq_next; prefine
theorem _root_.Px.tls13.inner_type_index_range.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.tls13.inner_type_index_range x0 x1) (Px.tls13.inner_type_index_range y0 x1) (Ok .none .none H) := by
  unfold _root_.tls13.inner_type_index_range Px.tls13.inner_type_index_range; prefine
theorem _root_.Px.tls13.inner_type_index.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.tls13.inner_type_index x0) (Px.tls13.inner_type_index y0) (Ok .none .none H) := by
  unfold _root_.tls13.inner_type_index Px.tls13.inner_type_index; prefine
theorem _root_.Px.tls13.send_fragment_limit.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.tls13.send_fragment_limit x0) (Px.tls13.send_fragment_limit x0) (Ok .none .none H) := by
  unfold _root_.tls13.send_fragment_limit Px.tls13.send_fragment_limit; prefine
theorem _root_.Px.tls13.protected_write_len.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.tls13.protected_write_len x0 x1) (Px.tls13.protected_write_len x0 x1) (Ok .none .none H) := by
  unfold _root_.tls13.protected_write_len Px.tls13.protected_write_len; prefine
end Ref
