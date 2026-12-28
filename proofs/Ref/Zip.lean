import Reps.Zip
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.zip.ascii_upper.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.zip.ascii_upper x0) (Px.zip.ascii_upper x0) (Ok .none .none H) := by
  unfold _root_.zip.ascii_upper Px.zip.ascii_upper; prefine
theorem _root_.Px.zip.in_range64.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64} {x2 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.zip.in_range64 x0 x1 x2) (Px.zip.in_range64 x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.zip.in_range64 Px.zip.in_range64; prefine
theorem _root_.Px.zip.clamp_int.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.zip.clamp_int x0 x1 x2) (Px.zip.clamp_int x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.zip.clamp_int Px.zip.clamp_int; prefine
theorem _root_.Px.zip.days_in_month.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.zip.days_in_month x0 x1) (Px.zip.days_in_month x0 x1) (Ok .none .none H) := by
  unfold _root_.zip.days_in_month Px.zip.days_in_month; prefine
theorem _root_.Px.zip.DosDateTime.new.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32} {x4 : Aeneas.Std.I32} {x5 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.zip.DosDateTime.new x0 x1 x2 x3 x4 x5) (Px.zip.DosDateTime.new x0 x1 x2 x3 x4 x5) (Ok .none .none H) := by
  unfold _root_.zip.DosDateTime.new Px.zip.DosDateTime.new; prefine
theorem _root_.Px.zip.DosDateTime.from_dos.ref {H : Heap} {x0 : Aeneas.Std.U32} {x1 : Aeneas.Std.U32}   :
    Refines Γ H (_root_.zip.DosDateTime.from_dos x0 x1) (Px.zip.DosDateTime.from_dos x0 x1) (Ok .none .none H) := by
  unfold _root_.zip.DosDateTime.from_dos Px.zip.DosDateTime.from_dos; prefine
theorem _root_.Px.zip.DosDateTime.to_dos.ref {H : Heap} {x0 : _root_.zip.DosDateTime}   :
    Refines Γ H (_root_.zip.DosDateTime.to_dos x0) (Px.zip.DosDateTime.to_dos x0) (Ok .none .none H) := by
  unfold _root_.zip.DosDateTime.to_dos Px.zip.DosDateTime.to_dos; prefine
end Ref
