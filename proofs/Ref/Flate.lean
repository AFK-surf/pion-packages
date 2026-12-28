import Reps.Flate
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.flate.adler32_pack.ref {H : Heap} {x0 : Aeneas.Std.U32} {x1 : Aeneas.Std.U32}   :
    Refines Γ H (_root_.flate.adler32_pack x0 x1) (Px.flate.adler32_pack x0 x1) (Ok .none .none H) := by
  unfold _root_.flate.adler32_pack Px.flate.adler32_pack; prefine
theorem _root_.Px.flate.huff_direct_entry.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.flate.huff_direct_entry x0 x1) (Px.flate.huff_direct_entry x0 x1) (Ok .none .none H) := by
  unfold _root_.flate.huff_direct_entry Px.flate.huff_direct_entry; prefine
theorem _root_.Px.flate.huff_subtable_entry.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.flate.huff_subtable_entry x0 x1) (Px.flate.huff_subtable_entry x0 x1) (Ok .none .none H) := by
  unfold _root_.flate.huff_subtable_entry Px.flate.huff_subtable_entry; prefine
theorem _root_.Px.flate.zlib_flevel.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.flate.zlib_flevel x0) (Px.flate.zlib_flevel x0) (Ok .none .none H) := by
  unfold _root_.flate.zlib_flevel Px.flate.zlib_flevel; prefine
theorem _root_.Px.flate.zlib_compute_flg.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.flate.zlib_compute_flg x0 x1) (Px.flate.zlib_compute_flg x0 x1) (Ok .none .none H) := by
  unfold _root_.flate.zlib_compute_flg Px.flate.zlib_compute_flg; prefine
theorem _root_.Px.flate.zlib_check_header.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.flate.zlib_check_header x0 x1) (Px.flate.zlib_check_header x0 x1) (Ok .none .none H) := by
  unfold _root_.flate.zlib_check_header Px.flate.zlib_check_header; prefine
end Ref
