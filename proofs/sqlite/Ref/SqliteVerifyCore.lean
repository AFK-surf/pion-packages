import Reps.SqliteVerifyCore
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.sqlite_verify_core.split_sorted_keys.ref {H : Heap} {F0 : Locs} {x0 : (Pion.Array Aeneas.Std.I64)} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.sqlite_verify_core.split_sorted_keys x0 x1 x2) (Px.sqlite_verify_core.split_sorted_keys y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.split_sorted_keys Px.sqlite_verify_core.split_sorted_keys; prefine
theorem _root_.Px.sqlite_verify_core.merge_sorted_keys.ref {H : Heap} {F0 : Locs} {x0 : (Pion.Array Aeneas.Std.I64)} {y0 : _} {x1 : Aeneas.Std.I64} {F2 : Locs} {x2 : (Pion.Array Aeneas.Std.I64)} {y2 : _} {x3 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0) (h2 : H.rep F2 x2 y2)  :
    Refines Γ H (_root_.sqlite_verify_core.merge_sorted_keys x0 x1 x2 x3) (Px.sqlite_verify_core.merge_sorted_keys y0 x1 y2 x3) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.merge_sorted_keys Px.sqlite_verify_core.merge_sorted_keys; prefine
theorem _root_.Px.sqlite_verify_core.redistribute_sorted_keys.ref {H : Heap} {F0 : Locs} {x0 : (Pion.Array Aeneas.Std.I64)} {y0 : _} {x1 : Aeneas.Std.I64} {F2 : Locs} {x2 : (Pion.Array Aeneas.Std.I64)} {y2 : _} {x3 : Aeneas.Std.I32} {x4 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0) (h2 : H.rep F2 x2 y2)  :
    Refines Γ H (_root_.sqlite_verify_core.redistribute_sorted_keys x0 x1 x2 x3 x4) (Px.sqlite_verify_core.redistribute_sorted_keys y0 x1 y2 x3 x4) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.redistribute_sorted_keys Px.sqlite_verify_core.redistribute_sorted_keys; prefine
theorem _root_.Px.sqlite_verify_core.SqliteError.to_string.ref {H : Heap} {x0 : _root_.sqlite_verify_core.SqliteError}   :
    Refines Γ H (_root_.sqlite_verify_core.SqliteError.to_string x0) (Px.sqlite_verify_core.SqliteError.to_string x0) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.SqliteError.to_string Px.sqlite_verify_core.SqliteError.to_string; prefine
theorem _root_.Px.sqlite_verify_core.encode_varint.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.sqlite_verify_core.encode_varint x0) (Px.sqlite_verify_core.encode_varint x0) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.encode_varint Px.sqlite_verify_core.encode_varint; prefine
theorem _root_.Px.sqlite_verify_core.read_varint.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.sqlite_verify_core.read_varint x0 x1 x2) (Px.sqlite_verify_core.read_varint y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.read_varint Px.sqlite_verify_core.read_varint; prefine
theorem _root_.Px.sqlite_verify_core.read_be16.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.sqlite_verify_core.read_be16 x0 x1) (Px.sqlite_verify_core.read_be16 y0 x1) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.read_be16 Px.sqlite_verify_core.read_be16; prefine
theorem _root_.Px.sqlite_verify_core.read_be32.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.sqlite_verify_core.read_be32 x0 x1) (Px.sqlite_verify_core.read_be32 y0 x1) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.read_be32 Px.sqlite_verify_core.read_be32; prefine
theorem _root_.Px.sqlite_verify_core.page_size_valid.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.sqlite_verify_core.page_size_valid x0) (Px.sqlite_verify_core.page_size_valid x0) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.page_size_valid Px.sqlite_verify_core.page_size_valid; prefine
theorem _root_.Px.sqlite_verify_core.parse_header.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.sqlite_verify_core.parse_header x0) (Px.sqlite_verify_core.parse_header y0) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.parse_header Px.sqlite_verify_core.parse_header; prefine
theorem _root_.Px.sqlite_verify_core.local_payload.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.U64} {x2 : Bool}   :
    Refines Γ H (_root_.sqlite_verify_core.local_payload x0 x1 x2) (Px.sqlite_verify_core.local_payload x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.local_payload Px.sqlite_verify_core.local_payload; prefine
theorem sqlite_local_payload_ne {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.U64} {x2 : Bool} {v : Aeneas.Std.I32}
    (h : _root_.sqlite_verify_core.local_payload x0 x1 x2 = .ok (.Ok v)) :
    (Pion.I64.to_uint64 (Pion.I32.to_int64 (Pion.I32.sub x0 4#i32))).bv ≠ 0 := conv_ne (sub_ne fun e => by
  subst e; unfold _root_.sqlite_verify_core.local_payload at h; rw [if_pos (by decide)] at h; simp only [Aeneas.Std.Result.ok.injEq] at h; cases h)
macro_rules | `(tactic| pdiv) => `(tactic| exact sqlite_local_payload_ne (by assumption))
theorem _root_.Px.sqlite_verify_core.overflow_pages.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.U64} {x2 : Bool}   :
    Refines Γ H (_root_.sqlite_verify_core.overflow_pages x0 x1 x2) (Px.sqlite_verify_core.overflow_pages x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.overflow_pages Px.sqlite_verify_core.overflow_pages; prefine
theorem _root_.Px.sqlite_verify_core.serial_length.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.sqlite_verify_core.serial_length x0) (Px.sqlite_verify_core.serial_length x0) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.serial_length Px.sqlite_verify_core.serial_length; prefine
theorem _root_.Px.sqlite_verify_core.checked_span.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.U64} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.sqlite_verify_core.checked_span x0 x1 x2) (Px.sqlite_verify_core.checked_span x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.checked_span Px.sqlite_verify_core.checked_span; prefine
theorem _root_.Px.sqlite_verify_core.record_spans.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.sqlite_verify_core.record_spans x0) (Px.sqlite_verify_core.record_spans y0) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.record_spans Px.sqlite_verify_core.record_spans; prefine
theorem _root_.Px.sqlite_verify_core.read_varint_fast.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.sqlite_verify_core.read_varint_fast x0 x1 x2) (Px.sqlite_verify_core.read_varint_fast y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.read_varint_fast Px.sqlite_verify_core.read_varint_fast; prefine
theorem _root_.Px.sqlite_verify_core.decode_small_serial_fast.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.sqlite_verify_core.decode_small_serial_fast x0) (Px.sqlite_verify_core.decode_small_serial_fast x0) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.decode_small_serial_fast Px.sqlite_verify_core.decode_small_serial_fast; prefine
theorem _root_.Px.sqlite_verify_core.index_numeric_affinity.ref {H : Heap} {x0 : _root_.sqlite_verify_core.IndexAffinity}   :
    Refines Γ H (_root_.sqlite_verify_core.index_numeric_affinity x0) (Px.sqlite_verify_core.index_numeric_affinity x0) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.index_numeric_affinity Px.sqlite_verify_core.index_numeric_affinity; prefine
theorem _root_.Px.sqlite_verify_core.index_affinity_coercion.ref {H : Heap} {x0 : _root_.sqlite_verify_core.IndexAffinity}   :
    Refines Γ H (_root_.sqlite_verify_core.index_affinity_coercion x0) (Px.sqlite_verify_core.index_affinity_coercion x0) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.index_affinity_coercion Px.sqlite_verify_core.index_affinity_coercion; prefine
theorem _root_.Px.sqlite_verify_core.index_comparison_coercion.ref {H : Heap} {x0 : _root_.sqlite_verify_core.IndexAffinity} {x1 : _root_.sqlite_verify_core.IndexAffinity}   :
    Refines Γ H (_root_.sqlite_verify_core.index_comparison_coercion x0 x1) (Px.sqlite_verify_core.index_comparison_coercion x0 x1) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.index_comparison_coercion Px.sqlite_verify_core.index_comparison_coercion; prefine
theorem _root_.Px.sqlite_verify_core.index_usable.ref {H : Heap} {x0 : _root_.sqlite_verify_core.IndexAffinity} {x1 : _root_.sqlite_verify_core.Collation} {x2 : _root_.sqlite_verify_core.Collation} {x3 : _root_.sqlite_verify_core.IndexPredicate} {x4 : _root_.sqlite_verify_core.IndexAffinity} {x5 : Bool} {x6 : Bool}   :
    Refines Γ H (_root_.sqlite_verify_core.index_usable x0 x1 x2 x3 x4 x5 x6) (Px.sqlite_verify_core.index_usable x0 x1 x2 x3 x4 x5 x6) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.index_usable Px.sqlite_verify_core.index_usable; prefine
theorem _root_.Px.sqlite_verify_core.next_journal.ref {H : Heap} {x0 : _root_.sqlite_verify_core.JournalState} {x1 : _root_.sqlite_verify_core.JournalEvent}   :
    Refines Γ H (_root_.sqlite_verify_core.next_journal x0 x1) (Px.sqlite_verify_core.next_journal x0 x1) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.next_journal Px.sqlite_verify_core.next_journal; prefine
theorem _root_.Px.sqlite_verify_core.next_tx_journal.ref {H : Heap} {x0 : _root_.sqlite_verify_core.TxJournalSm} {x1 : _root_.sqlite_verify_core.TxJournalEvent}   :
    Refines Γ H (_root_.sqlite_verify_core.next_tx_journal x0 x1) (Px.sqlite_verify_core.next_tx_journal x0 x1) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.next_tx_journal Px.sqlite_verify_core.next_tx_journal; prefine
theorem _root_.Px.sqlite_verify_core.recover_rollback_journal.ref {H : Heap} {x0 : Bool} {F1 : Locs} {x1 : (Option Pion.ImmBytes)} {y1 : _} {F2 : Locs} {x2 : _root_.sqlite_verify_core.RollbackImage} {y2 : _} (h1 : H.rep F1 x1 y1) (h2 : H.rep F2 x2 y2)  :
    Refines Γ H (_root_.sqlite_verify_core.recover_rollback_journal x0 x1 x2) (Px.sqlite_verify_core.recover_rollback_journal x0 y1 y2) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.recover_rollback_journal Px.sqlite_verify_core.recover_rollback_journal; prefine
theorem _root_.Px.sqlite_verify_core.write_be16.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.sqlite_verify_core.write_be16 x0 x1 x2) (Px.sqlite_verify_core.write_be16 y0 x1 x2) (Ok F0 F0 H) := by
  unfold _root_.sqlite_verify_core.write_be16 Px.sqlite_verify_core.write_be16; prefine
theorem _root_.Px.sqlite_verify_core.pending_byte_page.ref {H : Heap} {x0 : Aeneas.Std.I32}  (hz : DivOk 1073741824#i32 x0) :
    Refines Γ H (_root_.sqlite_verify_core.pending_byte_page x0) (Px.sqlite_verify_core.pending_byte_page x0) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.pending_byte_page Px.sqlite_verify_core.pending_byte_page; prefine
theorem sqlite_page_size_ok {x : Aeneas.Std.I32} {b c : Bool} (h : _root_.sqlite_verify_core.page_size_valid x = .ok b)
    (hc : ¬ ((!b) || c) = true) : DivOk 1073741824#i32 x := by
  unfold _root_.sqlite_verify_core.page_size_valid at h
  simp only [Aeneas.Std.Result.ok.injEq] at h
  subst h
  simp only [Bool.or_eq_true, Bool.not_eq_true', not_or, Bool.not_eq_false, Bool.and_eq_true, decide_eq_true_eq] at hc
  exact divOk_pos (by have := hc.1.1.1; scalar_tac)
macro_rules | `(tactic| pdiv) => `(tactic| exact sqlite_page_size_ok (by assumption) (by assumption))
theorem _root_.Px.sqlite_verify_core.page_alloc.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.U32}   :
    Refines Γ H (_root_.sqlite_verify_core.page_alloc x0 x1) (Px.sqlite_verify_core.page_alloc x0 x1) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.page_alloc Px.sqlite_verify_core.page_alloc; prefine
theorem _root_.Px.sqlite_verify_core.mark_extent.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.sqlite_verify_core.mark_extent x0 x1 x2) (Px.sqlite_verify_core.mark_extent y0 x1 x2) (Ok F0 F0 H) := by
  unfold _root_.sqlite_verify_core.mark_extent Px.sqlite_verify_core.mark_extent; prefine
theorem _root_.Px.sqlite_verify_core.find_freeblock.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32} {F4 : Locs} {x4 : Pion.Bytes} {y4 : _} {x5 : Aeneas.Std.I32} {x6 : Aeneas.Std.I32} {x7 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0) (h4 : H.rep F4 x4 y4)  :
    Refines Γ H (_root_.sqlite_verify_core.find_freeblock x0 x1 x2 x3 x4 x5 x6 x7) (Px.sqlite_verify_core.find_freeblock y0 x1 x2 x3 y4 x5 x6 x7) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.find_freeblock Px.sqlite_verify_core.find_freeblock; prefine
theorem _root_.Px.sqlite_verify_core.validate_page_space.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {F1 : Locs} {x1 : (Pion.Array Aeneas.Std.I32)} {y1 : _} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32} {x4 : Aeneas.Std.I32} {x5 : Aeneas.Std.I32} {x6 : Aeneas.Std.I32} {x7 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.sqlite_verify_core.validate_page_space x0 x1 x2 x3 x4 x5 x6 x7) (Px.sqlite_verify_core.validate_page_space y0 y1 x2 x3 x4 x5 x6 x7) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.validate_page_space Px.sqlite_verify_core.validate_page_space; prefine
theorem _root_.Px.sqlite_verify_core.btree_header_size.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.sqlite_verify_core.btree_header_size x0) (Px.sqlite_verify_core.btree_header_size x0) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.btree_header_size Px.sqlite_verify_core.btree_header_size; prefine
theorem _root_.Px.sqlite_verify_core.plan_insert.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : _root_.sqlite_verify_core.PageLayout} {F2 : Locs} {x2 : (Pion.Array Aeneas.Std.I32)} {y2 : _} {x3 : Aeneas.Std.I32} {x4 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0) (h2 : H.rep F2 x2 y2)  :
    Refines Γ H (_root_.sqlite_verify_core.plan_insert x0 x1 x2 x3 x4) (Px.sqlite_verify_core.plan_insert y0 x1 y2 x3 x4) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.plan_insert Px.sqlite_verify_core.plan_insert; prefine
theorem _root_.Px.sqlite_verify_core.insert_plan_fits.ref {H : Heap} {x0 : _root_.sqlite_verify_core.InsertPlan} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.sqlite_verify_core.insert_plan_fits x0 x1 x2) (Px.sqlite_verify_core.insert_plan_fits x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.insert_plan_fits Px.sqlite_verify_core.insert_plan_fits; prefine
theorem _root_.Px.sqlite_verify_core.apply_insert.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : _root_.sqlite_verify_core.InsertPlan} {x3 : Aeneas.Std.I32} {F4 : Locs} {x4 : Pion.Bytes} {y4 : _} (h0 : H.rep F0 x0 y0) (h4 : H.rep F4 x4 y4) (d0_4 : F0.Disj F4) :
    Refines Γ H (_root_.sqlite_verify_core.apply_insert x0 x1 x2 x3 x4) (Px.sqlite_verify_core.apply_insert y0 x1 x2 x3 y4) (Ok F0 F0 H) := by
  unfold _root_.sqlite_verify_core.apply_insert Px.sqlite_verify_core.apply_insert; prefine
theorem _root_.Px.sqlite_verify_core.insert_cell.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : _root_.sqlite_verify_core.PageLayout} {F2 : Locs} {x2 : (Pion.Array Aeneas.Std.I32)} {y2 : _} {x3 : Aeneas.Std.I32} {F4 : Locs} {x4 : Pion.Bytes} {y4 : _} (h0 : H.rep F0 x0 y0) (h2 : H.rep F2 x2 y2) (h4 : H.rep F4 x4 y4) (d0_2 : F0.Disj F2) (d0_4 : F0.Disj F4) :
    Refines Γ H (_root_.sqlite_verify_core.insert_cell x0 x1 x2 x3 x4) (Px.sqlite_verify_core.insert_cell y0 x1 y2 x3 y4) (Ok F0 (F0.or F4) H) := by
  unfold _root_.sqlite_verify_core.insert_cell Px.sqlite_verify_core.insert_cell; prefine
theorem _root_.Px.sqlite_verify_core.packed_cell_offset.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.sqlite_verify_core.packed_cell_offset x0) (Px.sqlite_verify_core.packed_cell_offset x0) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.packed_cell_offset Px.sqlite_verify_core.packed_cell_offset; prefine
theorem _root_.Px.sqlite_verify_core.move_right.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {F2 : Locs} {x2 : Pion.Bytes} {y2 : _} {x3 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0) (h2 : H.rep F2 x2 y2) (d2_0 : F2.Disj F0) :
    Refines Γ H (_root_.sqlite_verify_core.move_right x0 x1 x2 x3) (Px.sqlite_verify_core.move_right y0 x1 y2 x3) (Ok F2 F2 H) := by
  unfold _root_.sqlite_verify_core.move_right Px.sqlite_verify_core.move_right; prefine
theorem _root_.Px.sqlite_verify_core.move_left.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {F2 : Locs} {x2 : Pion.Bytes} {y2 : _} {x3 : Aeneas.Std.I32} {F4 : Locs} {x4 : Pion.Bytes} {y4 : _} (h0 : H.rep F0 x0 y0) (h2 : H.rep F2 x2 y2) (h4 : H.rep F4 x4 y4) (d0_2 : F0.Disj F2) (d0_4 : F0.Disj F4) (d2_4 : F2.Disj F4) :
    Refines Γ H (_root_.sqlite_verify_core.move_left x0 x1 x2 x3 x4) (Px.sqlite_verify_core.move_left y0 x1 y2 x3 y4) (Ok ((F0.or F2).or F4) ((F0.or F2).or F4) H) := by
  unfold _root_.sqlite_verify_core.move_left Px.sqlite_verify_core.move_left; prefine
theorem _root_.Px.sqlite_verify_core.balance_siblings.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} {F2 : Locs} {x2 : Pion.Bytes} {y2 : _} {F3 : Locs} {x3 : Pion.Bytes} {y3 : _} {F4 : Locs} {x4 : Pion.Bytes} {y4 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (h2 : H.rep F2 x2 y2) (h3 : H.rep F3 x3 y3) (h4 : H.rep F4 x4 y4) (d0_1 : F0.Disj F1) (d0_2 : F0.Disj F2) (d0_3 : F0.Disj F3) (d0_4 : F0.Disj F4) (d1_2 : F1.Disj F2) (d1_3 : F1.Disj F3) (d1_4 : F1.Disj F4) (d2_3 : F2.Disj F3) (d2_4 : F2.Disj F4) (d3_4 : F3.Disj F4) :
    Refines Γ H (_root_.sqlite_verify_core.balance_siblings x0 x1 x2 x3 x4) (Px.sqlite_verify_core.balance_siblings y0 y1 y2 y3 y4) (Ok ((((F0.or F1).or F2).or F3).or F4) ((((F0.or F1).or F2).or F3).or F4) H) := by
  unfold _root_.sqlite_verify_core.balance_siblings Px.sqlite_verify_core.balance_siblings; prefine
theorem _root_.Px.sqlite_verify_core.compare_u64.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.sqlite_verify_core.compare_u64 x0 x1) (Px.sqlite_verify_core.compare_u64 x0 x1) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.compare_u64 Px.sqlite_verify_core.compare_u64; prefine
theorem _root_.Px.sqlite_verify_core.compare_i64.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.sqlite_verify_core.compare_i64 x0 x1) (Px.sqlite_verify_core.compare_i64 x0 x1) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.compare_i64 Px.sqlite_verify_core.compare_i64; prefine
theorem _root_.Px.sqlite_verify_core.compare_magnitude.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.sqlite_verify_core.compare_magnitude x0 x1) (Px.sqlite_verify_core.compare_magnitude x0 x1) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.compare_magnitude Px.sqlite_verify_core.compare_magnitude; prefine
theorem _root_.Px.sqlite_verify_core.compare_int_double.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Pion.Double}   :
    Refines Γ H (_root_.sqlite_verify_core.compare_int_double x0 x1) (Px.sqlite_verify_core.compare_int_double x0 x1) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.compare_int_double Px.sqlite_verify_core.compare_int_double; prefine
theorem _root_.Px.sqlite_verify_core.compare_reals.ref {H : Heap} {x0 : Pion.Double} {x1 : Pion.Double}   :
    Refines Γ H (_root_.sqlite_verify_core.compare_reals x0 x1) (Px.sqlite_verify_core.compare_reals x0 x1) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.compare_reals Px.sqlite_verify_core.compare_reals; prefine
theorem _root_.Px.sqlite_verify_core.storage_class.ref {H : Heap} {F0 : Locs} {x0 : _root_.sqlite_verify_core.DiskVal} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.sqlite_verify_core.storage_class x0) (Px.sqlite_verify_core.storage_class y0) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.storage_class Px.sqlite_verify_core.storage_class; prefine
theorem _root_.Px.sqlite_verify_core.compare_int.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.sqlite_verify_core.compare_int x0 x1) (Px.sqlite_verify_core.compare_int x0 x1) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.compare_int Px.sqlite_verify_core.compare_int; prefine
theorem _root_.Px.sqlite_verify_core.ascii_lower.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.sqlite_verify_core.ascii_lower x0) (Px.sqlite_verify_core.ascii_lower x0) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.ascii_lower Px.sqlite_verify_core.ascii_lower; prefine
theorem _root_.Px.sqlite_verify_core.bytes_compare.ref {H : Heap} {F0 : Locs} {x0 : Pion.ImmBytes} {y0 : _} {x1 : Aeneas.Std.I32} {F2 : Locs} {x2 : Pion.ImmBytes} {y2 : _} {x3 : Aeneas.Std.I32} {x4 : Bool} (h0 : H.rep F0 x0 y0) (h2 : H.rep F2 x2 y2)  :
    Refines Γ H (_root_.sqlite_verify_core.bytes_compare x0 x1 x2 x3 x4) (Px.sqlite_verify_core.bytes_compare y0 x1 y2 x3 x4) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.bytes_compare Px.sqlite_verify_core.bytes_compare; prefine
theorem _root_.Px.sqlite_verify_core.utf16_unit.ref {H : Heap} {F0 : Locs} {x0 : Pion.ImmBytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Bool} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.sqlite_verify_core.utf16_unit x0 x1 x2) (Px.sqlite_verify_core.utf16_unit y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.utf16_unit Px.sqlite_verify_core.utf16_unit; prefine
theorem _root_.Px.sqlite_verify_core.next_utf16.ref {H : Heap} {F0 : Locs} {x0 : Pion.ImmBytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Bool} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.sqlite_verify_core.next_utf16 x0 x1 x2 x3) (Px.sqlite_verify_core.next_utf16 y0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.next_utf16 Px.sqlite_verify_core.next_utf16; prefine
theorem _root_.Px.sqlite_verify_core.utf8_width.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.sqlite_verify_core.utf8_width x0) (Px.sqlite_verify_core.utf8_width x0) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.utf8_width Px.sqlite_verify_core.utf8_width; prefine
theorem _root_.Px.sqlite_verify_core.utf16_as_utf8_length.ref {H : Heap} {F0 : Locs} {x0 : Pion.ImmBytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Bool} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.sqlite_verify_core.utf16_as_utf8_length x0 x1 x2 x3) (Px.sqlite_verify_core.utf16_as_utf8_length y0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.utf16_as_utf8_length Px.sqlite_verify_core.utf16_as_utf8_length; prefine
theorem _root_.Px.sqlite_verify_core.trimmed_utf8.ref {H : Heap} {F0 : Locs} {x0 : Pion.ImmBytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.sqlite_verify_core.trimmed_utf8 x0) (Px.sqlite_verify_core.trimmed_utf8 y0) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.trimmed_utf8 Px.sqlite_verify_core.trimmed_utf8; prefine
theorem _root_.Px.sqlite_verify_core.utf16_end.ref {H : Heap} {F0 : Locs} {x0 : Pion.ImmBytes} {y0 : _} {x1 : Bool} {x2 : Bool} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.sqlite_verify_core.utf16_end x0 x1 x2) (Px.sqlite_verify_core.utf16_end y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.utf16_end Px.sqlite_verify_core.utf16_end; prefine
theorem _root_.Px.sqlite_verify_core.compare_utf16.ref {H : Heap} {F0 : Locs} {x0 : Pion.ImmBytes} {y0 : _} {F1 : Locs} {x1 : Pion.ImmBytes} {y1 : _} {x2 : Bool} {x3 : Bool} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.sqlite_verify_core.compare_utf16 x0 x1 x2 x3) (Px.sqlite_verify_core.compare_utf16 y0 y1 x2 x3) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.compare_utf16 Px.sqlite_verify_core.compare_utf16; prefine
theorem _root_.Px.sqlite_verify_core.compare_text.ref {H : Heap} {F0 : Locs} {x0 : Pion.ImmBytes} {y0 : _} {F1 : Locs} {x1 : Pion.ImmBytes} {y1 : _} {x2 : _root_.sqlite_verify_core.TextEnc} {x3 : _root_.sqlite_verify_core.Collation} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.sqlite_verify_core.compare_text x0 x1 x2 x3) (Px.sqlite_verify_core.compare_text y0 y1 x2 x3) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.compare_text Px.sqlite_verify_core.compare_text; prefine
theorem _root_.Px.sqlite_verify_core.compare_values.ref {H : Heap} {F0 : Locs} {x0 : _root_.sqlite_verify_core.DiskVal} {y0 : _} {F1 : Locs} {x1 : _root_.sqlite_verify_core.DiskVal} {y1 : _} {x2 : _root_.sqlite_verify_core.TextEnc} {x3 : _root_.sqlite_verify_core.Collation} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.sqlite_verify_core.compare_values x0 x1 x2 x3) (Px.sqlite_verify_core.compare_values y0 y1 x2 x3) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.compare_values Px.sqlite_verify_core.compare_values; prefine
theorem _root_.Px.sqlite_verify_core.wal_append_frame.ref {H : Heap} {F0 : Locs} {x0 : (Pion.Array _root_.sqlite_verify_core.WalFrame)} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : _root_.sqlite_verify_core.WalFrame} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.sqlite_verify_core.wal_append_frame x0 x1 x2) (Px.sqlite_verify_core.wal_append_frame y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.wal_append_frame Px.sqlite_verify_core.wal_append_frame; prefine
theorem _root_.Px.sqlite_verify_core.wal_resolve_page.ref {H : Heap} {F0 : Locs} {x0 : (Pion.Array _root_.sqlite_verify_core.WalFrame)} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.U32} {x4 : (Option Aeneas.Std.U64)} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.sqlite_verify_core.wal_resolve_page x0 x1 x2 x3 x4) (Px.sqlite_verify_core.wal_resolve_page y0 x1 x2 x3 x4) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.wal_resolve_page Px.sqlite_verify_core.wal_resolve_page; prefine
theorem _root_.Px.sqlite_verify_core.clamp_wal_mark.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : (Option Aeneas.Std.I32)}   :
    Refines Γ H (_root_.sqlite_verify_core.clamp_wal_mark x0 x1) (Px.sqlite_verify_core.clamp_wal_mark x0 x1) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.clamp_wal_mark Px.sqlite_verify_core.clamp_wal_mark; prefine
theorem _root_.Px.sqlite_verify_core.wal_safe_backfill_frame.ref {H : Heap} {F0 : Locs} {x0 : (Pion.Array _root_.sqlite_verify_core.WalFrame)} {y0 : _} {x1 : (Option Aeneas.Std.I32)} {x2 : (Option Aeneas.Std.I32)} {x3 : Bool} {x4 : (Option Aeneas.Std.I32)} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.sqlite_verify_core.wal_safe_backfill_frame x0 x1 x2 x3 x4) (Px.sqlite_verify_core.wal_safe_backfill_frame y0 x1 x2 x3 x4) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.wal_safe_backfill_frame Px.sqlite_verify_core.wal_safe_backfill_frame; prefine
theorem _root_.Px.sqlite_verify_core.wal_backfill_page.ref {H : Heap} {F0 : Locs} {x0 : (Pion.Array _root_.sqlite_verify_core.WalFrame)} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.U32} {x4 : (Option Aeneas.Std.U64)} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.sqlite_verify_core.wal_backfill_page x0 x1 x2 x3 x4) (Px.sqlite_verify_core.wal_backfill_page y0 x1 x2 x3 x4) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.wal_backfill_page Px.sqlite_verify_core.wal_backfill_page; prefine
theorem _root_.Px.sqlite_verify_core.next_wal_checkpoint.ref {H : Heap} {x0 : _root_.sqlite_verify_core.WalCheckpoint} {x1 : _root_.sqlite_verify_core.WalCheckpointEvent} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.sqlite_verify_core.next_wal_checkpoint x0 x1 x2 x3) (Px.sqlite_verify_core.next_wal_checkpoint x0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.sqlite_verify_core.next_wal_checkpoint Px.sqlite_verify_core.next_wal_checkpoint; prefine
end Ref
