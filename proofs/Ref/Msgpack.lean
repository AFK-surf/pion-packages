import Reps.Msgpack
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.msgpack.uint_encoded_size.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.msgpack.uint_encoded_size x0) (Px.msgpack.uint_encoded_size x0) (Ok .none .none H) := by
  unfold _root_.msgpack.uint_encoded_size Px.msgpack.uint_encoded_size; prefine
theorem _root_.Px.msgpack.int_encoded_size.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.msgpack.int_encoded_size x0) (Px.msgpack.int_encoded_size x0) (Ok .none .none H) := by
  unfold _root_.msgpack.int_encoded_size Px.msgpack.int_encoded_size; prefine
theorem _root_.Px.msgpack.float32_to_double_bits.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.msgpack.float32_to_double_bits x0) (Px.msgpack.float32_to_double_bits x0) (Ok .none .none H) := by
  unfold _root_.msgpack.float32_to_double_bits Px.msgpack.float32_to_double_bits; prefine
theorem _root_.Px.msgpack.double_bits_to_float32_exact.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.msgpack.double_bits_to_float32_exact x0) (Px.msgpack.double_bits_to_float32_exact x0) (Ok .none .none H) := by
  unfold _root_.msgpack.double_bits_to_float32_exact Px.msgpack.double_bits_to_float32_exact; prefine
end Ref
