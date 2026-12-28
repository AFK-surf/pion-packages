import Reps.Resp
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.resp.crc16_bit_step.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.resp.crc16_bit_step x0) (Px.resp.crc16_bit_step x0) (Ok .none .none H) := by
  unfold _root_.resp.crc16_bit_step Px.resp.crc16_bit_step; prefine
theorem _root_.Px.resp.crc16_to_slot.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.resp.crc16_to_slot x0) (Px.resp.crc16_to_slot x0) (Ok .none .none H) := by
  unfold _root_.resp.crc16_to_slot Px.resp.crc16_to_slot; prefine
theorem _root_.Px.resp.is_valid_cluster_slot.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.resp.is_valid_cluster_slot x0) (Px.resp.is_valid_cluster_slot x0) (Ok .none .none H) := by
  unfold _root_.resp.is_valid_cluster_slot Px.resp.is_valid_cluster_slot; prefine
theorem _root_.Px.resp.i64_parse_will_overflow.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64} {x2 : Bool}   :
    Refines Γ H (_root_.resp.i64_parse_will_overflow x0 x1 x2) (Px.resp.i64_parse_will_overflow x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.resp.i64_parse_will_overflow Px.resp.i64_parse_will_overflow; prefine
theorem _root_.Px.resp.hex_nibble.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.resp.hex_nibble x0) (Px.resp.hex_nibble x0) (Ok .none .none H) := by
  unfold _root_.resp.hex_nibble Px.resp.hex_nibble; prefine
theorem _root_.Px.resp.is_inline_space.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.resp.is_inline_space x0) (Px.resp.is_inline_space x0) (Ok .none .none H) := by
  unfold _root_.resp.is_inline_space Px.resp.is_inline_space; prefine
theorem _root_.Px.resp.is_resp_prefix.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.resp.is_resp_prefix x0) (Px.resp.is_resp_prefix x0) (Ok .none .none H) := by
  unfold _root_.resp.is_resp_prefix Px.resp.is_resp_prefix; prefine
theorem _root_.Px.resp.effective_max_buffer_bytes.ref {H : Heap} {x0 : _root_.resp.RespLimits}   :
    Refines Γ H (_root_.resp.effective_max_buffer_bytes x0) (Px.resp.effective_max_buffer_bytes x0) (Ok .none .none H) := by
  unfold _root_.resp.effective_max_buffer_bytes Px.resp.effective_max_buffer_bytes; prefine
end Ref
