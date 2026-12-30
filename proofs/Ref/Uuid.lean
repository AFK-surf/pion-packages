import Reps.Uuid
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.uuid.Ulid.from_parts.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64} {x2 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.uuid.Ulid.from_parts x0 x1 x2) (Px.uuid.Ulid.from_parts x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.uuid.Ulid.from_parts Px.uuid.Ulid.from_parts; prefine
theorem _root_.Px.uuid.Ulid.timestamp_ms.ref {H : Heap} {x0 : _root_.uuid.Ulid}   :
    Refines Γ H (_root_.uuid.Ulid.timestamp_ms x0) (Px.uuid.Ulid.timestamp_ms x0) (Ok .none .none H) := by
  unfold _root_.uuid.Ulid.timestamp_ms Px.uuid.Ulid.timestamp_ms; prefine
theorem _root_.Px.uuid.Ulid.random_parts.ref {H : Heap} {x0 : _root_.uuid.Ulid}   :
    Refines Γ H (_root_.uuid.Ulid.random_parts x0) (Px.uuid.Ulid.random_parts x0) (Ok .none .none H) := by
  unfold _root_.uuid.Ulid.random_parts Px.uuid.Ulid.random_parts; prefine
theorem _root_.Px.uuid.Ulid.compare.ref {H : Heap} {x0 : _root_.uuid.Ulid} {x1 : _root_.uuid.Ulid}   :
    Refines Γ H (_root_.uuid.Ulid.compare x0 x1) (Px.uuid.Ulid.compare x0 x1) (Ok .none .none H) := by
  unfold _root_.uuid.Ulid.compare Px.uuid.Ulid.compare; prefine
theorem _root_.Px.uuid.Ulid.increment.ref {H : Heap} {x0 : _root_.uuid.Ulid}   :
    Refines Γ H (_root_.uuid.Ulid.increment x0) (Px.uuid.Ulid.increment x0) (Ok .none .none H) := by
  unfold _root_.uuid.Ulid.increment Px.uuid.Ulid.increment; prefine
theorem _root_.Px.uuid.hex_val_char.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.uuid.hex_val_char x0) (Px.uuid.hex_val_char x0) (Ok .none .none H) := by
  unfold _root_.uuid.hex_val_char Px.uuid.hex_val_char; prefine
theorem _root_.Px.uuid.hex_char_lower.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.uuid.hex_char_lower x0) (Px.uuid.hex_char_lower x0) (Ok .none .none H) := by
  unfold _root_.uuid.hex_char_lower Px.uuid.hex_char_lower; prefine
theorem _root_.Px.uuid.hex_char_upper.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.uuid.hex_char_upper x0) (Px.uuid.hex_char_upper x0) (Ok .none .none H) := by
  unfold _root_.uuid.hex_char_upper Px.uuid.hex_char_upper; prefine
theorem _root_.Px.uuid.ascii_lower.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.uuid.ascii_lower x0) (Px.uuid.ascii_lower x0) (Ok .none .none H) := by
  unfold _root_.uuid.ascii_lower Px.uuid.ascii_lower; prefine
theorem _root_.Px.uuid.set_version_and_variant.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U64} {x2 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.uuid.set_version_and_variant x0 x1 x2) (Px.uuid.set_version_and_variant x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.uuid.set_version_and_variant Px.uuid.set_version_and_variant; prefine
theorem _root_.Px.uuid.Uuid.nil.ref {H : Heap}    :
    Refines Γ H (_root_.uuid.Uuid.nil) (Px.uuid.Uuid.nil) (Ok .none .none H) := by
  unfold _root_.uuid.Uuid.nil Px.uuid.Uuid.nil; prefine
theorem _root_.Px.uuid.Uuid.max.ref {H : Heap}    :
    Refines Γ H (_root_.uuid.Uuid.max) (Px.uuid.Uuid.max) (Ok .none .none H) := by
  unfold _root_.uuid.Uuid.max Px.uuid.Uuid.max; prefine
theorem _root_.Px.uuid.Uuid.from_u64_pair.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.uuid.Uuid.from_u64_pair x0 x1) (Px.uuid.Uuid.from_u64_pair x0 x1) (Ok .none .none H) := by
  unfold _root_.uuid.Uuid.from_u64_pair Px.uuid.Uuid.from_u64_pair; prefine
theorem _root_.Px.uuid.Uuid.as_u64_pair.ref {H : Heap} {x0 : _root_.uuid.Uuid}   :
    Refines Γ H (_root_.uuid.Uuid.as_u64_pair x0) (Px.uuid.Uuid.as_u64_pair x0) (Ok .none .none H) := by
  unfold _root_.uuid.Uuid.as_u64_pair Px.uuid.Uuid.as_u64_pair; prefine
theorem _root_.Px.uuid.Uuid.from_bytes.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.uuid.Uuid.from_bytes x0) (Px.uuid.Uuid.from_bytes y0) (Ok .none .none H) := by
  unfold _root_.uuid.Uuid.from_bytes Px.uuid.Uuid.from_bytes; prefine
theorem _root_.Px.uuid.Uuid.new_v7_from_parts.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.uuid.Uuid.new_v7_from_parts x0 x1 x2) (Px.uuid.Uuid.new_v7_from_parts x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.uuid.Uuid.new_v7_from_parts Px.uuid.Uuid.new_v7_from_parts; prefine
theorem _root_.Px.uuid.Uuid.new_v8.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.uuid.Uuid.new_v8 x0) (Px.uuid.Uuid.new_v8 y0) (Ok .none .none H) := by
  unfold _root_.uuid.Uuid.new_v8 Px.uuid.Uuid.new_v8; prefine
theorem _root_.Px.uuid.Uuid.is_nil.ref {H : Heap} {x0 : _root_.uuid.Uuid}   :
    Refines Γ H (_root_.uuid.Uuid.is_nil x0) (Px.uuid.Uuid.is_nil x0) (Ok .none .none H) := by
  unfold _root_.uuid.Uuid.is_nil Px.uuid.Uuid.is_nil; prefine
theorem _root_.Px.uuid.Uuid.is_max.ref {H : Heap} {x0 : _root_.uuid.Uuid}   :
    Refines Γ H (_root_.uuid.Uuid.is_max x0) (Px.uuid.Uuid.is_max x0) (Ok .none .none H) := by
  unfold _root_.uuid.Uuid.is_max Px.uuid.Uuid.is_max; prefine
theorem _root_.Px.uuid.Uuid.version_num.ref {H : Heap} {x0 : _root_.uuid.Uuid}   :
    Refines Γ H (_root_.uuid.Uuid.version_num x0) (Px.uuid.Uuid.version_num x0) (Ok .none .none H) := by
  unfold _root_.uuid.Uuid.version_num Px.uuid.Uuid.version_num; prefine
theorem _root_.Px.uuid.Uuid.variant.ref {H : Heap} {x0 : _root_.uuid.Uuid}   :
    Refines Γ H (_root_.uuid.Uuid.variant x0) (Px.uuid.Uuid.variant x0) (Ok .none .none H) := by
  unfold _root_.uuid.Uuid.variant Px.uuid.Uuid.variant; prefine
theorem _root_.Px.uuid.Uuid.version.ref {H : Heap} {x0 : _root_.uuid.Uuid}   :
    Refines Γ H (_root_.uuid.Uuid.version x0) (Px.uuid.Uuid.version x0) (Ok .none .none H) := by
  unfold _root_.uuid.Uuid.version Px.uuid.Uuid.version; prefine
theorem _root_.Px.uuid.Uuid.timestamp_ms.ref {H : Heap} {x0 : _root_.uuid.Uuid}   :
    Refines Γ H (_root_.uuid.Uuid.timestamp_ms x0) (Px.uuid.Uuid.timestamp_ms x0) (Ok .none .none H) := by
  unfold _root_.uuid.Uuid.timestamp_ms Px.uuid.Uuid.timestamp_ms; prefine
theorem _root_.Px.uuid.Uuid.compare.ref {H : Heap} {x0 : _root_.uuid.Uuid} {x1 : _root_.uuid.Uuid}   :
    Refines Γ H (_root_.uuid.Uuid.compare x0 x1) (Px.uuid.Uuid.compare x0 x1) (Ok .none .none H) := by
  unfold _root_.uuid.Uuid.compare Px.uuid.Uuid.compare; prefine
end Ref
