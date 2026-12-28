import Reps.Base64
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.base64.b32_tail_symbols.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.base64.b32_tail_symbols x0) (Px.base64.b32_tail_symbols x0) (Ok .none .none H) := by
  unfold _root_.base64.b32_tail_symbols Px.base64.b32_tail_symbols; prefine
theorem _root_.Px.base64.b32_encoded_len.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Bool}   :
    Refines Γ H (_root_.base64.b32_encoded_len x0 x1) (Px.base64.b32_encoded_len x0 x1) (Ok .none .none H) := by
  unfold _root_.base64.b32_encoded_len Px.base64.b32_encoded_len; prefine
theorem _root_.Px.base64.b32_tail_bytes.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.base64.b32_tail_bytes x0) (Px.base64.b32_tail_bytes x0) (Ok .none .none H) := by
  unfold _root_.base64.b32_tail_bytes Px.base64.b32_tail_bytes; prefine
theorem _root_.Px.base64.encoded_len.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Bool}   :
    Refines Γ H (_root_.base64.encoded_len x0 x1) (Px.base64.encoded_len x0 x1) (Ok .none .none H) := by
  unfold _root_.base64.encoded_len Px.base64.encoded_len; prefine
theorem _root_.Px.base64.b64_decoded_len.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.base64.b64_decoded_len x0) (Px.base64.b64_decoded_len x0) (Ok .none .none H) := by
  unfold _root_.base64.b64_decoded_len Px.base64.b64_decoded_len; prefine
theorem _root_.Px.base64.b64_pack3.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.base64.b64_pack3 x0 x1 x2) (Px.base64.b64_pack3 x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.base64.b64_pack3 Px.base64.b64_pack3; prefine
theorem _root_.Px.base64.b64_pack4_sextets.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.base64.b64_pack4_sextets x0 x1 x2 x3) (Px.base64.b64_pack4_sextets x0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.base64.b64_pack4_sextets Px.base64.b64_pack4_sextets; prefine
theorem _root_.Px.base64.hex_encoded_len.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.base64.hex_encoded_len x0) (Px.base64.hex_encoded_len x0) (Ok .none .none H) := by
  unfold _root_.base64.hex_encoded_len Px.base64.hex_encoded_len; prefine
theorem _root_.Px.base64.hex_decoded_len.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.base64.hex_decoded_len x0) (Px.base64.hex_decoded_len x0) (Ok .none .none H) := by
  unfold _root_.base64.hex_decoded_len Px.base64.hex_decoded_len; prefine
theorem _root_.Px.base64.hex_pack_byte.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.base64.hex_pack_byte x0 x1) (Px.base64.hex_pack_byte x0 x1) (Ok .none .none H) := by
  unfold _root_.base64.hex_pack_byte Px.base64.hex_pack_byte; prefine
end Ref
