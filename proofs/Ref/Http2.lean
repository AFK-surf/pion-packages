import Reps.Http2
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.http2.is_remote_stream_parity.ref {H : Heap} {x0 : Bool} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http2.is_remote_stream_parity x0 x1) (Px.http2.is_remote_stream_parity x0 x1) (Ok .none .none H) := by
  unfold _root_.http2.is_remote_stream_parity Px.http2.is_remote_stream_parity; prefine
theorem _root_.Px.http2.flow_window_add_ok.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.http2.flow_window_add_ok x0 x1) (Px.http2.flow_window_add_ok x0 x1) (Ok .none .none H) := by
  unfold _root_.http2.flow_window_add_ok Px.http2.flow_window_add_ok; prefine
theorem _root_.Px.http2.can_recv_data_in_state.ref {H : Heap} {x0 : _root_.http2.StreamState}   :
    Refines Γ H (_root_.http2.can_recv_data_in_state x0) (Px.http2.can_recv_data_in_state x0) (Ok .none .none H) := by
  unfold _root_.http2.can_recv_data_in_state Px.http2.can_recv_data_in_state; prefine
theorem _root_.Px.http2.next_state_on_recv_end_stream.ref {H : Heap} {x0 : _root_.http2.StreamState}   :
    Refines Γ H (_root_.http2.next_state_on_recv_end_stream x0) (Px.http2.next_state_on_recv_end_stream x0) (Ok .none .none H) := by
  unfold _root_.http2.next_state_on_recv_end_stream Px.http2.next_state_on_recv_end_stream; prefine
theorem _root_.Px.http2.pack_u24_b0.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http2.pack_u24_b0 x0) (Px.http2.pack_u24_b0 x0) (Ok .none .none H) := by
  unfold _root_.http2.pack_u24_b0 Px.http2.pack_u24_b0; prefine
theorem _root_.Px.http2.pack_u24_b1.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http2.pack_u24_b1 x0) (Px.http2.pack_u24_b1 x0) (Ok .none .none H) := by
  unfold _root_.http2.pack_u24_b1 Px.http2.pack_u24_b1; prefine
theorem _root_.Px.http2.pack_u24_b2.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http2.pack_u24_b2 x0) (Px.http2.pack_u24_b2 x0) (Ok .none .none H) := by
  unfold _root_.http2.pack_u24_b2 Px.http2.pack_u24_b2; prefine
theorem _root_.Px.http2.unpack_u24_be.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http2.unpack_u24_be x0 x1 x2) (Px.http2.unpack_u24_be x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.http2.unpack_u24_be Px.http2.unpack_u24_be; prefine
theorem _root_.Px.http2.pack_u31_b0.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http2.pack_u31_b0 x0) (Px.http2.pack_u31_b0 x0) (Ok .none .none H) := by
  unfold _root_.http2.pack_u31_b0 Px.http2.pack_u31_b0; prefine
theorem _root_.Px.http2.pack_u31_b1.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http2.pack_u31_b1 x0) (Px.http2.pack_u31_b1 x0) (Ok .none .none H) := by
  unfold _root_.http2.pack_u31_b1 Px.http2.pack_u31_b1; prefine
theorem _root_.Px.http2.pack_u31_b2.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http2.pack_u31_b2 x0) (Px.http2.pack_u31_b2 x0) (Ok .none .none H) := by
  unfold _root_.http2.pack_u31_b2 Px.http2.pack_u31_b2; prefine
theorem _root_.Px.http2.pack_u31_b3.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http2.pack_u31_b3 x0) (Px.http2.pack_u31_b3 x0) (Ok .none .none H) := by
  unfold _root_.http2.pack_u31_b3 Px.http2.pack_u31_b3; prefine
theorem _root_.Px.http2.unpack_u31_be.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http2.unpack_u31_be x0 x1 x2 x3) (Px.http2.unpack_u31_be x0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.http2.unpack_u31_be Px.http2.unpack_u31_be; prefine
theorem _root_.Px.http2.pack_priority_dep.ref {H : Heap} {x0 : Bool} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http2.pack_priority_dep x0 x1) (Px.http2.pack_priority_dep x0 x1) (Ok .none .none H) := by
  unfold _root_.http2.pack_priority_dep Px.http2.pack_priority_dep; prefine
theorem _root_.Px.http2.unpack_priority_exclusive.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.http2.unpack_priority_exclusive x0) (Px.http2.unpack_priority_exclusive x0) (Ok .none .none H) := by
  unfold _root_.http2.unpack_priority_exclusive Px.http2.unpack_priority_exclusive; prefine
theorem _root_.Px.http2.unpack_priority_dep.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.http2.unpack_priority_dep x0) (Px.http2.unpack_priority_dep x0) (Ok .none .none H) := by
  unfold _root_.http2.unpack_priority_dep Px.http2.unpack_priority_dep; prefine
theorem _root_.Px.http2.is_valid_h2_name_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http2.is_valid_h2_name_byte x0) (Px.http2.is_valid_h2_name_byte x0) (Ok .none .none H) := by
  unfold _root_.http2.is_valid_h2_name_byte Px.http2.is_valid_h2_name_byte; prefine
theorem _root_.Px.http2.is_h2_value_ctl.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.http2.is_h2_value_ctl x0) (Px.http2.is_h2_value_ctl x0) (Ok .none .none H) := by
  unfold _root_.http2.is_h2_value_ctl Px.http2.is_h2_value_ctl; prefine
end Ref
