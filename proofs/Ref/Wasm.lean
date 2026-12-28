import Reps.Wasm
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.wasm.section_order_rank.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.wasm.section_order_rank x0) (Px.wasm.section_order_rank x0) (Ok .none .none H) := by
  unfold _root_.wasm.section_order_rank Px.wasm.section_order_rank; prefine
theorem _root_.Px.wasm.leb128_i32_single_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.wasm.leb128_i32_single_byte x0) (Px.wasm.leb128_i32_single_byte x0) (Ok .none .none H) := by
  unfold _root_.wasm.leb128_i32_single_byte Px.wasm.leb128_i32_single_byte; prefine
theorem _root_.Px.wasm.leb128_u32_5th_valid.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.wasm.leb128_u32_5th_valid x0) (Px.wasm.leb128_u32_5th_valid x0) (Ok .none .none H) := by
  unfold _root_.wasm.leb128_u32_5th_valid Px.wasm.leb128_u32_5th_valid; prefine
theorem _root_.Px.wasm.leb128_i32_5th_valid.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.wasm.leb128_i32_5th_valid x0) (Px.wasm.leb128_i32_5th_valid x0) (Ok .none .none H) := by
  unfold _root_.wasm.leb128_i32_5th_valid Px.wasm.leb128_i32_5th_valid; prefine
theorem _root_.Px.wasm.val_type_code.ref {H : Heap} {x0 : _root_.wasm.ValType}   :
    Refines Γ H (_root_.wasm.val_type_code x0) (Px.wasm.val_type_code x0) (Ok .none .none H) := by
  unfold _root_.wasm.val_type_code Px.wasm.val_type_code; prefine
theorem _root_.Px.wasm.val_type_from_code.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.wasm.val_type_from_code x0) (Px.wasm.val_type_from_code x0) (Ok .none .none H) := by
  unfold _root_.wasm.val_type_from_code Px.wasm.val_type_from_code; prefine
theorem _root_.Px.wasm.stack_type_compat.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.wasm.stack_type_compat x0 x1) (Px.wasm.stack_type_compat x0 x1) (Ok .none .none H) := by
  unfold _root_.wasm.stack_type_compat Px.wasm.stack_type_compat; prefine
theorem _root_.Px.wasm.limits_err_code.ref {H : Heap} {x0 : _root_.wasm.Limits} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.wasm.limits_err_code x0 x1) (Px.wasm.limits_err_code x0 x1) (Ok .none .none H) := by
  unfold _root_.wasm.limits_err_code Px.wasm.limits_err_code; prefine
end Ref
