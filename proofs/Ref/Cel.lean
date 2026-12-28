import Reps.Cel
import Px.Cel
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.cel.is_ident_start.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.cel.is_ident_start x0) (Px.cel.is_ident_start x0) (Ok .none .none H) := by
  unfold _root_.cel.is_ident_start Px.cel.is_ident_start; prefine
theorem _root_.Px.cel.is_ident_cont.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.cel.is_ident_cont x0) (Px.cel.is_ident_cont x0) (Ok .none .none H) := by
  unfold _root_.cel.is_ident_cont Px.cel.is_ident_cont; prefine
theorem _root_.Px.cel.is_digit.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.cel.is_digit x0) (Px.cel.is_digit x0) (Ok .none .none H) := by
  unfold _root_.cel.is_digit Px.cel.is_digit; prefine
theorem _root_.Px.cel.hex_val.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.cel.hex_val x0) (Px.cel.hex_val x0) (Ok .none .none H) := by
  unfold _root_.cel.hex_val Px.cel.hex_val; prefine
theorem _root_.Px.cel.int_to_u64.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.cel.int_to_u64 x0) (Px.cel.int_to_u64 x0) (Ok .none .none H) := by
  unfold _root_.cel.int_to_u64 Px.cel.int_to_u64; prefine
theorem _root_.Px.cel.i64_add_overflows.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.cel.i64_add_overflows x0 x1) (Px.cel.i64_add_overflows x0 x1) (Ok .none .none H) := by
  unfold _root_.cel.i64_add_overflows Px.cel.i64_add_overflows; prefine
theorem _root_.Px.cel.i64_sub_overflows.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.cel.i64_sub_overflows x0 x1) (Px.cel.i64_sub_overflows x0 x1) (Ok .none .none H) := by
  unfold _root_.cel.i64_sub_overflows Px.cel.i64_sub_overflows; prefine
theorem _root_.Px.cel.u64_add_overflows.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.cel.u64_add_overflows x0 x1) (Px.cel.u64_add_overflows x0 x1) (Ok .none .none H) := by
  unfold _root_.cel.u64_add_overflows Px.cel.u64_add_overflows; prefine
theorem _root_.Px.cel.u64_mul_overflows.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.cel.u64_mul_overflows x0 x1) (Px.cel.u64_mul_overflows x0 x1) (Ok .none .none H) := by
  unfold _root_.cel.u64_mul_overflows Px.cel.u64_mul_overflows; prefine
theorem _root_.Px.cel.cmp_i64_u64.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.cel.cmp_i64_u64 x0 x1) (Px.cel.cmp_i64_u64 x0 x1) (Ok .none .none H) := by
  unfold _root_.cel.cmp_i64_u64 Px.cel.cmp_i64_u64; prefine
end Ref
namespace RefR
open Iris Iris.BI Iris.ProgramLogic Iris.ProgramLogic.Language
variable {Γ : Ctx} [Γ.HasCode Px.cel.codes]
inductive Calls_cel_type_eq : CallSpec → Prop
  | mk {H : Heap} {F0 : Locs} {x0 : _root_.cel.CelType} {y0 : _} {F1 : Locs} {x1 : _root_.cel.CelType} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) : Calls_cel_type_eq { β := Bool, id := "fn:cel::cel_type_eq", env := [], args := [Codec.encode y0, Codec.encode y1], H := H, Q := fun b H' => ∃ a, (_root_.cel.cel_type_eq x0 x1) = .ok a ∧ (Ok .none .none H) a b H' }
theorem _root_.Px.cel.cel_type_eq.rref [k : Γ.Knows Calls_cel_type_eq] {H : Heap} {F0 : Locs} {x0 : _root_.cel.CelType} {y0 : _} {F1 : Locs} {x1 : _root_.cel.CelType} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) :
    Refines Γ H (_root_.cel.cel_type_eq x0 x1) (Px.cel.cel_type_eq y0 y1) (Ok .none .none H) := k.ref (.mk h0 h1)
theorem _root_.Px.cel.cel_type_eq.body.ref [Γ.Knows Calls_cel_type_eq] {H : Heap} {F0 : Locs} {x0 : _root_.cel.CelType} {y0 : _} {F1 : Locs} {x1 : _root_.cel.CelType} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) :
    Refines Γ H (_root_.cel.cel_type_eq x0 x1) (Px.cel.cel_type_eq.body y0 y1) (Ok .none .none H) := by
  unfold _root_.cel.cel_type_eq Px.cel.cel_type_eq.body; prefine
theorem Calls_cel_type_eq.known : Γ.Knows Calls_cel_type_eq := by
  refine Ctx.recur (cs := Px.cel.codes) fun s hs => ?_
  cases hs with
  | mk h0 h1 => exact ⟨Px.cel.cel_type_eq.code, _, by simp [Px.cel.codes, Px.cel.«codes 0»], by
      simp only [Px.cel.cel_type_eq.code, decodeM, Codec.decode_encode, pionM_pure_bind], Px.cel.cel_type_eq.body.ref (Γ := Γ.know Calls_cel_type_eq) h0 h1⟩
theorem _root_.Px.cel.cel_type_eq.ref {H : Heap} {F0 : Locs} {x0 : _root_.cel.CelType} {y0 : _} {F1 : Locs} {x1 : _root_.cel.CelType} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) :
    Refines Γ H (_root_.cel.cel_type_eq x0 x1) (Px.cel.cel_type_eq y0 y1) (Ok .none .none H) := (Calls_cel_type_eq.known (Γ := Γ)).ref (.mk h0 h1)
inductive Calls_is_assignable : CallSpec → Prop
  | mk {H : Heap} {F0 : Locs} {x0 : _root_.cel.CelType} {y0 : _} {F1 : Locs} {x1 : _root_.cel.CelType} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) : Calls_is_assignable { β := Bool, id := "fn:cel::is_assignable", env := [], args := [Codec.encode y0, Codec.encode y1], H := H, Q := fun b H' => ∃ a, (_root_.cel.is_assignable x0 x1) = .ok a ∧ (Ok .none .none H) a b H' }
theorem _root_.Px.cel.is_assignable.rref [k : Γ.Knows Calls_is_assignable] {H : Heap} {F0 : Locs} {x0 : _root_.cel.CelType} {y0 : _} {F1 : Locs} {x1 : _root_.cel.CelType} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) :
    Refines Γ H (_root_.cel.is_assignable x0 x1) (Px.cel.is_assignable y0 y1) (Ok .none .none H) := k.ref (.mk h0 h1)
theorem _root_.Px.cel.is_assignable.body.ref [Γ.Knows Calls_is_assignable] {H : Heap} {F0 : Locs} {x0 : _root_.cel.CelType} {y0 : _} {F1 : Locs} {x1 : _root_.cel.CelType} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) :
    Refines Γ H (_root_.cel.is_assignable x0 x1) (Px.cel.is_assignable.body y0 y1) (Ok .none .none H) := by
  unfold _root_.cel.is_assignable Px.cel.is_assignable.body; prefine
theorem Calls_is_assignable.known : Γ.Knows Calls_is_assignable := by
  refine Ctx.recur (cs := Px.cel.codes) fun s hs => ?_
  cases hs with
  | mk h0 h1 => exact ⟨Px.cel.is_assignable.code, _, by simp [Px.cel.codes, Px.cel.«codes 0»], by
      simp only [Px.cel.is_assignable.code, decodeM, Codec.decode_encode, pionM_pure_bind], Px.cel.is_assignable.body.ref (Γ := Γ.know Calls_is_assignable) h0 h1⟩
theorem _root_.Px.cel.is_assignable.ref {H : Heap} {F0 : Locs} {x0 : _root_.cel.CelType} {y0 : _} {F1 : Locs} {x1 : _root_.cel.CelType} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) :
    Refines Γ H (_root_.cel.is_assignable x0 x1) (Px.cel.is_assignable y0 y1) (Ok .none .none H) := (Calls_is_assignable.known (Γ := Γ)).ref (.mk h0 h1)
end RefR
