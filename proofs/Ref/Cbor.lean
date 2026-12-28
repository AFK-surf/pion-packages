import Reps.Cbor
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.cbor.is_canonical_arg.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.cbor.is_canonical_arg x0 x1) (Px.cbor.is_canonical_arg x0 x1) (Ok .none .none H) := by
  unfold _root_.cbor.is_canonical_arg Px.cbor.is_canonical_arg; prefine
theorem _root_.Px.cbor.head_size_u64.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.cbor.head_size_u64 x0) (Px.cbor.head_size_u64 x0) (Ok .none .none H) := by
  unfold _root_.cbor.head_size_u64 Px.cbor.head_size_u64; prefine
theorem _root_.Px.cbor.head_size_int.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.cbor.head_size_int x0) (Px.cbor.head_size_int x0) (Ok .none .none H) := by
  unfold _root_.cbor.head_size_int Px.cbor.head_size_int; prefine
theorem _root_.Px.cbor.float16_to_double_bits.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.cbor.float16_to_double_bits x0) (Px.cbor.float16_to_double_bits x0) (Ok .none .none H) := by
  unfold _root_.cbor.float16_to_double_bits Px.cbor.float16_to_double_bits; prefine
theorem _root_.Px.cbor.double_bits_to_float16_exact.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.cbor.double_bits_to_float16_exact x0) (Px.cbor.double_bits_to_float16_exact x0) (Ok .none .none H) := by
  unfold _root_.cbor.double_bits_to_float16_exact Px.cbor.double_bits_to_float16_exact; prefine
end Ref
