import Reps.Json5
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.json5.hash_needs_grow.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.json5.hash_needs_grow x0 x1) (Px.json5.hash_needs_grow x0 x1) (Ok .none .none H) := by
  unfold _root_.json5.hash_needs_grow Px.json5.hash_needs_grow; prefine
theorem _root_.Px.json5.hash_next_slot.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.json5.hash_next_slot x0 x1) (Px.json5.hash_next_slot x0 x1) (Ok .none .none H) := by
  unfold _root_.json5.hash_next_slot Px.json5.hash_next_slot; prefine
theorem _root_.Px.json5.is_high_surrogate.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.json5.is_high_surrogate x0) (Px.json5.is_high_surrogate x0) (Ok .none .none H) := by
  unfold _root_.json5.is_high_surrogate Px.json5.is_high_surrogate; prefine
theorem _root_.Px.json5.is_low_surrogate.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.json5.is_low_surrogate x0) (Px.json5.is_low_surrogate x0) (Ok .none .none H) := by
  unfold _root_.json5.is_low_surrogate Px.json5.is_low_surrogate; prefine
theorem _root_.Px.json5.decode_surrogate_pair.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.json5.decode_surrogate_pair x0 x1) (Px.json5.decode_surrogate_pair x0 x1) (Ok .none .none H) := by
  unfold _root_.json5.decode_surrogate_pair Px.json5.decode_surrogate_pair; prefine
theorem _root_.Px.json5.pack_hex2.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.json5.pack_hex2 x0 x1) (Px.json5.pack_hex2 x0 x1) (Ok .none .none H) := by
  unfold _root_.json5.pack_hex2 Px.json5.pack_hex2; prefine
theorem _root_.Px.json5.pointer_escape_suffix.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.json5.pointer_escape_suffix x0) (Px.json5.pointer_escape_suffix x0) (Ok .none .none H) := by
  unfold _root_.json5.pointer_escape_suffix Px.json5.pointer_escape_suffix; prefine
theorem _root_.Px.json5.pointer_unescape_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.json5.pointer_unescape_byte x0) (Px.json5.pointer_unescape_byte x0) (Ok .none .none H) := by
  unfold _root_.json5.pointer_unescape_byte Px.json5.pointer_unescape_byte; prefine
theorem _root_.Px.json5.ascii_lut_flags.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.json5.ascii_lut_flags x0) (Px.json5.ascii_lut_flags x0) (Ok .none .none H) := by
  unfold _root_.json5.ascii_lut_flags Px.json5.ascii_lut_flags; prefine
theorem _root_.Px.json5.is_unicode_j5_ws.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.json5.is_unicode_j5_ws x0) (Px.json5.is_unicode_j5_ws x0) (Ok .none .none H) := by
  unfold _root_.json5.is_unicode_j5_ws Px.json5.is_unicode_j5_ws; prefine
end Ref
