import Reps.Tar
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.tar.block_padding.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.tar.block_padding x0) (Px.tar.block_padding x0) (Ok .none .none H) := by
  unfold _root_.tar.block_padding Px.tar.block_padding; prefine
theorem _root_.Px.tar.padded_size.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.tar.padded_size x0) (Px.tar.padded_size x0) (Ok .none .none H) := by
  unfold _root_.tar.padded_size Px.tar.padded_size; prefine
theorem _root_.Px.tar.fits_in_octal.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.tar.fits_in_octal x0 x1) (Px.tar.fits_in_octal x0 x1) (Ok .none .none H) := by
  unfold _root_.tar.fits_in_octal Px.tar.fits_in_octal; prefine
theorem _root_.Px.tar.fits_in_base256.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.tar.fits_in_base256 x0 x1) (Px.tar.fits_in_base256 x0 x1) (Ok .none .none H) := by
  unfold _root_.tar.fits_in_base256 Px.tar.fits_in_base256; prefine
theorem _root_.Px.tar.parse_octal_slice.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.tar.parse_octal_slice x0 x1 x2) (Px.tar.parse_octal_slice y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.tar.parse_octal_slice Px.tar.parse_octal_slice; prefine
theorem _root_.Px.tar.parse_numeric_slice.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.tar.parse_numeric_slice x0 x1 x2) (Px.tar.parse_numeric_slice y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.tar.parse_numeric_slice Px.tar.parse_numeric_slice; prefine
theorem _root_.Px.tar.format_octal_into.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I64} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.tar.format_octal_into x0 x1 x2 x3) (Px.tar.format_octal_into y0 x1 x2 x3) (Ok F0 F0 H) := by
  unfold _root_.tar.format_octal_into Px.tar.format_octal_into; prefine
theorem _root_.Px.tar.format_numeric_into.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I64} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.tar.format_numeric_into x0 x1 x2 x3) (Px.tar.format_numeric_into y0 x1 x2 x3) (Ok F0 F0 H) := by
  unfold _root_.tar.format_numeric_into Px.tar.format_numeric_into; prefine
theorem _root_.Px.tar.format_numeric.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.tar.format_numeric x0 x1) (Px.tar.format_numeric x0 x1) (Ok .none .none H) := by
  unfold _root_.tar.format_numeric Px.tar.format_numeric; prefine
theorem _root_.Px.tar.ascii_upper.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.tar.ascii_upper x0) (Px.tar.ascii_upper x0) (Ok .none .none H) := by
  unfold _root_.tar.ascii_upper Px.tar.ascii_upper; prefine
theorem _root_.Px.tar.is_path_sep.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.tar.is_path_sep x0) (Px.tar.is_path_sep x0) (Ok .none .none H) := by
  unfold _root_.tar.is_path_sep Px.tar.is_path_sep; prefine
theorem _root_.Px.tar.is_dotdot_segment.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.tar.is_dotdot_segment x0 x1 x2) (Px.tar.is_dotdot_segment y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.tar.is_dotdot_segment Px.tar.is_dotdot_segment; prefine
theorem _root_.Px.tar.has_invalid_path_byte.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.tar.has_invalid_path_byte x0) (Px.tar.has_invalid_path_byte y0) (Ok .none .none H) := by
  unfold _root_.tar.has_invalid_path_byte Px.tar.has_invalid_path_byte; prefine
theorem _root_.Px.tar.is_windows_reserved_name.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.tar.is_windows_reserved_name x0 x1 x2) (Px.tar.is_windows_reserved_name y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.tar.is_windows_reserved_name Px.tar.is_windows_reserved_name; prefine
theorem _root_.Px.tar.validate_extract_path_bytes.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.tar.validate_extract_path_bytes x0) (Px.tar.validate_extract_path_bytes y0) (Ok .none .none H) := by
  unfold _root_.tar.validate_extract_path_bytes Px.tar.validate_extract_path_bytes; prefine
theorem _root_.Px.tar.type_reg.ref {H : Heap}    :
    Refines Γ H (_root_.tar.type_reg) (Px.tar.type_reg) (Ok .none .none H) := by
  unfold _root_.tar.type_reg Px.tar.type_reg; prefine
theorem _root_.Px.tar.type_reg_a.ref {H : Heap}    :
    Refines Γ H (_root_.tar.type_reg_a) (Px.tar.type_reg_a) (Ok .none .none H) := by
  unfold _root_.tar.type_reg_a Px.tar.type_reg_a; prefine
theorem _root_.Px.tar.type_link.ref {H : Heap}    :
    Refines Γ H (_root_.tar.type_link) (Px.tar.type_link) (Ok .none .none H) := by
  unfold _root_.tar.type_link Px.tar.type_link; prefine
theorem _root_.Px.tar.type_symlink.ref {H : Heap}    :
    Refines Γ H (_root_.tar.type_symlink) (Px.tar.type_symlink) (Ok .none .none H) := by
  unfold _root_.tar.type_symlink Px.tar.type_symlink; prefine
theorem _root_.Px.tar.type_char.ref {H : Heap}    :
    Refines Γ H (_root_.tar.type_char) (Px.tar.type_char) (Ok .none .none H) := by
  unfold _root_.tar.type_char Px.tar.type_char; prefine
theorem _root_.Px.tar.type_block.ref {H : Heap}    :
    Refines Γ H (_root_.tar.type_block) (Px.tar.type_block) (Ok .none .none H) := by
  unfold _root_.tar.type_block Px.tar.type_block; prefine
theorem _root_.Px.tar.type_dir.ref {H : Heap}    :
    Refines Γ H (_root_.tar.type_dir) (Px.tar.type_dir) (Ok .none .none H) := by
  unfold _root_.tar.type_dir Px.tar.type_dir; prefine
theorem _root_.Px.tar.type_fifo.ref {H : Heap}    :
    Refines Γ H (_root_.tar.type_fifo) (Px.tar.type_fifo) (Ok .none .none H) := by
  unfold _root_.tar.type_fifo Px.tar.type_fifo; prefine
theorem _root_.Px.tar.type_cont.ref {H : Heap}    :
    Refines Γ H (_root_.tar.type_cont) (Px.tar.type_cont) (Ok .none .none H) := by
  unfold _root_.tar.type_cont Px.tar.type_cont; prefine
theorem _root_.Px.tar.type_x_header.ref {H : Heap}    :
    Refines Γ H (_root_.tar.type_x_header) (Px.tar.type_x_header) (Ok .none .none H) := by
  unfold _root_.tar.type_x_header Px.tar.type_x_header; prefine
theorem _root_.Px.tar.type_x_global_header.ref {H : Heap}    :
    Refines Γ H (_root_.tar.type_x_global_header) (Px.tar.type_x_global_header) (Ok .none .none H) := by
  unfold _root_.tar.type_x_global_header Px.tar.type_x_global_header; prefine
theorem _root_.Px.tar.type_gnu_sparse.ref {H : Heap}    :
    Refines Γ H (_root_.tar.type_gnu_sparse) (Px.tar.type_gnu_sparse) (Ok .none .none H) := by
  unfold _root_.tar.type_gnu_sparse Px.tar.type_gnu_sparse; prefine
theorem _root_.Px.tar.type_gnu_long_name.ref {H : Heap}    :
    Refines Γ H (_root_.tar.type_gnu_long_name) (Px.tar.type_gnu_long_name) (Ok .none .none H) := by
  unfold _root_.tar.type_gnu_long_name Px.tar.type_gnu_long_name; prefine
theorem _root_.Px.tar.type_gnu_long_link.ref {H : Heap}    :
    Refines Γ H (_root_.tar.type_gnu_long_link) (Px.tar.type_gnu_long_link) (Ok .none .none H) := by
  unfold _root_.tar.type_gnu_long_link Px.tar.type_gnu_long_link; prefine
end Ref
