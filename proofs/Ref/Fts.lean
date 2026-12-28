import Reps.Fts
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.fts.hit_tiebreak_cmp.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64} {x2 : Aeneas.Std.I64} {x3 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.fts.hit_tiebreak_cmp x0 x1 x2 x3) (Px.fts.hit_tiebreak_cmp x0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.fts.hit_tiebreak_cmp Px.fts.hit_tiebreak_cmp; prefine
theorem _root_.Px.fts.snippet_normalize_ws.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.fts.snippet_normalize_ws x0) (Px.fts.snippet_normalize_ws x0) (Ok .none .none H) := by
  unfold _root_.fts.snippet_normalize_ws Px.fts.snippet_normalize_ws; prefine
theorem _root_.Px.fts.snippet_context_before.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.fts.snippet_context_before x0) (Px.fts.snippet_context_before x0) (Ok .none .none H) := by
  unfold _root_.fts.snippet_context_before Px.fts.snippet_context_before; prefine
theorem _root_.Px.fts.snippet_win_end.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.fts.snippet_win_end x0 x1 x2) (Px.fts.snippet_win_end x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.fts.snippet_win_end Px.fts.snippet_win_end; prefine
theorem _root_.Px.fts.snippet_range_gt.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.fts.snippet_range_gt x0 x1 x2 x3) (Px.fts.snippet_range_gt x0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.fts.snippet_range_gt Px.fts.snippet_range_gt; prefine
theorem _root_.Px.fts.is_cjk_cp.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.fts.is_cjk_cp x0) (Px.fts.is_cjk_cp x0) (Ok .none .none H) := by
  unfold _root_.fts.is_cjk_cp Px.fts.is_cjk_cp; prefine
theorem _root_.Px.fts.is_ascii_word_cp.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.fts.is_ascii_word_cp x0) (Px.fts.is_ascii_word_cp x0) (Ok .none .none H) := by
  unfold _root_.fts.is_ascii_word_cp Px.fts.is_ascii_word_cp; prefine
theorem _root_.Px.fts.sanitize_scalar.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.fts.sanitize_scalar x0) (Px.fts.sanitize_scalar x0) (Ok .none .none H) := by
  unfold _root_.fts.sanitize_scalar Px.fts.sanitize_scalar; prefine
theorem _root_.Px.fts.cp_utf8_len.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.fts.cp_utf8_len x0) (Px.fts.cp_utf8_len x0) (Ok .none .none H) := by
  unfold _root_.fts.cp_utf8_len Px.fts.cp_utf8_len; prefine
theorem _root_.Px.fts.fold_greek_cyrillic.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.fts.fold_greek_cyrillic x0) (Px.fts.fold_greek_cyrillic x0) (Ok .none .none H) := by
  unfold _root_.fts.fold_greek_cyrillic Px.fts.fold_greek_cyrillic; prefine
theorem _root_.Px.fts.fold_ascii_cp.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.fts.fold_ascii_cp x0) (Px.fts.fold_ascii_cp x0) (Ok .none .none H) := by
  unfold _root_.fts.fold_ascii_cp Px.fts.fold_ascii_cp; prefine
end Ref
