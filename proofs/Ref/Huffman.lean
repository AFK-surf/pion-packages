import Reps.Huffman
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.huffman.huffman_table.ref {H : Heap}    :
    Refines Γ H (_root_.huffman.huffman_table) (Px.huffman.huffman_table) (Ok .none .none H) := by
  unfold _root_.huffman.huffman_table Px.huffman.huffman_table; prefine
theorem _root_.Px.huffman.huffman_entry.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.huffman.huffman_entry x0) (Px.huffman.huffman_entry x0) (Ok .none .none H) := by
  unfold _root_.huffman.huffman_entry Px.huffman.huffman_entry; prefine
theorem _root_.Px.huffman.huffman_encoded_len_with.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {F1 : Locs} {x1 : (Pion.ImmArray Aeneas.Std.U64)} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.huffman.huffman_encoded_len_with x0 x1) (Px.huffman.huffman_encoded_len_with y0 y1) (Ok .none .none H) := by
  unfold _root_.huffman.huffman_encoded_len_with Px.huffman.huffman_encoded_len_with; prefine
theorem _root_.Px.huffman.huffman_encoded_len.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.huffman.huffman_encoded_len x0) (Px.huffman.huffman_encoded_len y0) (Ok .none .none H) := by
  unfold _root_.huffman.huffman_encoded_len Px.huffman.huffman_encoded_len; prefine
theorem _root_.Px.huffman.encode_bounded.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32} {F4 : Locs} {x4 : (Pion.ImmArray Aeneas.Std.U64)} {y4 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (h4 : H.rep F4 x4 y4) (d1_0 : F1.Disj F0) (d1_4 : F1.Disj F4) :
    Refines Γ H (_root_.huffman.encode_bounded x0 x1 x2 x3 x4) (Px.huffman.encode_bounded y0 y1 x2 x3 y4) (Ok F1 F1 H) := by
  unfold _root_.huffman.encode_bounded Px.huffman.encode_bounded; prefine
theorem _root_.Px.huffman.huffman_encode_into.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} {x2 : Aeneas.Std.I32} {F3 : Locs} {x3 : (Pion.ImmArray Aeneas.Std.U64)} {y3 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (h3 : H.rep F3 x3 y3) (d1_0 : F1.Disj F0) (d1_3 : F1.Disj F3) :
    Refines Γ H (_root_.huffman.huffman_encode_into x0 x1 x2 x3) (Px.huffman.huffman_encode_into y0 y1 x2 y3) (Ok F1 F1 H) := by
  unfold _root_.huffman.huffman_encode_into Px.huffman.huffman_encode_into; prefine
theorem _root_.Px.huffman.huffman_encode_if_shorter.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} {x2 : Aeneas.Std.I32} {F3 : Locs} {x3 : (Pion.ImmArray Aeneas.Std.U64)} {y3 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (h3 : H.rep F3 x3 y3) (d1_0 : F1.Disj F0) (d1_3 : F1.Disj F3) :
    Refines Γ H (_root_.huffman.huffman_encode_if_shorter x0 x1 x2 x3) (Px.huffman.huffman_encode_if_shorter y0 y1 x2 y3) (Ok F1 F1 H) := by
  unfold _root_.huffman.huffman_encode_if_shorter Px.huffman.huffman_encode_if_shorter; prefine
theorem _root_.Px.huffman.huffman_encode.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.huffman.huffman_encode x0) (Px.huffman.huffman_encode y0) (Ok .none .none H) := by
  unfold _root_.huffman.huffman_encode Px.huffman.huffman_encode; prefine
theorem _root_.Px.huffman.HuffDecodeTables.new.ref {H : Heap}    :
    Refines Γ H (_root_.huffman.HuffDecodeTables.new) (Px.huffman.HuffDecodeTables.new) (Ok .none .none H) := by
  unfold _root_.huffman.HuffDecodeTables.new Px.huffman.HuffDecodeTables.new; prefine
theorem _root_.Px.huffman.huffman_decode_into.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {F3 : Locs} {x3 : Pion.Bytes} {y3 : _} {F4 : Locs} {x4 : _root_.huffman.HuffDecodeTables} {y4 : _} (h0 : H.rep F0 x0 y0) (h3 : H.rep F3 x3 y3) (h4 : H.rep F4 x4 y4) (d3_0 : F3.Disj F0) (d3_4 : F3.Disj F4) :
    Refines Γ H (_root_.huffman.huffman_decode_into x0 x1 x2 x3 x4) (Px.huffman.huffman_decode_into y0 x1 x2 y3 y4) (Ok F3 F3 H) := by
  unfold _root_.huffman.huffman_decode_into Px.huffman.huffman_decode_into; prefine
theorem _root_.Px.huffman.huffman_decode_into_fixed.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {F3 : Locs} {x3 : (Pion.FixedArray Aeneas.Std.U8)} {y3 : _} {F4 : Locs} {x4 : _root_.huffman.HuffDecodeTables} {y4 : _} (h0 : H.rep F0 x0 y0) (h3 : H.rep F3 x3 y3) (h4 : H.rep F4 x4 y4) (d3_0 : F3.Disj F0) (d3_4 : F3.Disj F4) :
    Refines Γ H (_root_.huffman.huffman_decode_into_fixed x0 x1 x2 x3 x4) (Px.huffman.huffman_decode_into_fixed y0 x1 x2 y3 y4) (Ok F3 F3 H) := by
  unfold _root_.huffman.huffman_decode_into_fixed Px.huffman.huffman_decode_into_fixed; prefine
theorem _root_.Px.huffman.huffman_decode_slice_with.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {F3 : Locs} {x3 : _root_.huffman.HuffDecodeTables} {y3 : _} (h0 : H.rep F0 x0 y0) (h3 : H.rep F3 x3 y3)  :
    Refines Γ H (_root_.huffman.huffman_decode_slice_with x0 x1 x2 x3) (Px.huffman.huffman_decode_slice_with y0 x1 x2 y3) (Ok .none .none H) := by
  unfold _root_.huffman.huffman_decode_slice_with Px.huffman.huffman_decode_slice_with; prefine
theorem _root_.Px.huffman.huffman_decode.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.huffman.huffman_decode x0) (Px.huffman.huffman_decode y0) (Ok .none .none H) := by
  unfold _root_.huffman.huffman_decode Px.huffman.huffman_decode; prefine
end Ref
