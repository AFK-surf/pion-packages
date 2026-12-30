import Reps.Websocket
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.websocket.mask_byte_xor.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.websocket.mask_byte_xor x0 x1) (Px.websocket.mask_byte_xor x0 x1) (Ok .none .none H) := by
  unfold _root_.websocket.mask_byte_xor Px.websocket.mask_byte_xor; prefine
theorem _root_.Px.websocket.mask_key_byte.ref {H : Heap} {x0 : Aeneas.Std.U32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.websocket.mask_key_byte x0 x1) (Px.websocket.mask_key_byte x0 x1) (Ok .none .none H) := by
  unfold _root_.websocket.mask_key_byte Px.websocket.mask_key_byte; prefine
theorem _root_.Px.websocket.encoded_ext_len.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.websocket.encoded_ext_len x0) (Px.websocket.encoded_ext_len x0) (Ok .none .none H) := by
  unfold _root_.websocket.encoded_ext_len Px.websocket.encoded_ext_len; prefine
theorem _root_.Px.websocket.encoded_header_len.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Bool}   :
    Refines Γ H (_root_.websocket.encoded_header_len x0 x1) (Px.websocket.encoded_header_len x0 x1) (Ok .none .none H) := by
  unfold _root_.websocket.encoded_header_len Px.websocket.encoded_header_len; prefine
theorem _root_.Px.websocket.opcode_to_int.ref {H : Heap} {x0 : _root_.websocket.Opcode}   :
    Refines Γ H (_root_.websocket.opcode_to_int x0) (Px.websocket.opcode_to_int x0) (Ok .none .none H) := by
  unfold _root_.websocket.opcode_to_int Px.websocket.opcode_to_int; prefine
theorem _root_.Px.websocket.opcode_from_int.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.websocket.opcode_from_int x0) (Px.websocket.opcode_from_int x0) (Ok .none .none H) := by
  unfold _root_.websocket.opcode_from_int Px.websocket.opcode_from_int; prefine
theorem _root_.Px.websocket.check_ext_len64.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I64} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.websocket.check_ext_len64 x0 x1 x2) (Px.websocket.check_ext_len64 x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.websocket.check_ext_len64 Px.websocket.check_ext_len64; prefine
theorem _root_.Px.websocket.utf8_dfa_step.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.websocket.utf8_dfa_step x0 x1) (Px.websocket.utf8_dfa_step x0 x1) (Ok .none .none H) := by
  unfold _root_.websocket.utf8_dfa_step Px.websocket.utf8_dfa_step; prefine
end Ref
