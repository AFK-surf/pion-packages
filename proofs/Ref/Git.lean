import Reps.Git
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.git.delta_copy_size_decode.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.git.delta_copy_size_decode x0) (Px.git.delta_copy_size_decode x0) (Ok .none .none H) := by
  unfold _root_.git.delta_copy_size_decode Px.git.delta_copy_size_decode; prefine
theorem _root_.Px.git.delta_copy_size_encode.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.git.delta_copy_size_encode x0) (Px.git.delta_copy_size_encode x0) (Ok .none .none H) := by
  unfold _root_.git.delta_copy_size_encode Px.git.delta_copy_size_encode; prefine
theorem _root_.Px.git.delta_copy_range_ok.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32} {x4 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.git.delta_copy_range_ok x0 x1 x2 x3 x4) (Px.git.delta_copy_range_ok x0 x1 x2 x3 x4) (Ok .none .none H) := by
  unfold _root_.git.delta_copy_range_ok Px.git.delta_copy_range_ok; prefine
theorem _root_.Px.git.index_v2_padded_len.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.git.index_v2_padded_len x0) (Px.git.index_v2_padded_len x0) (Ok .none .none H) := by
  unfold _root_.git.index_v2_padded_len Px.git.index_v2_padded_len; prefine
theorem _root_.Px.git.index_v2_pad_bytes.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.git.index_v2_pad_bytes x0) (Px.git.index_v2_pad_bytes x0) (Ok .none .none H) := by
  unfold _root_.git.index_v2_pad_bytes Px.git.index_v2_pad_bytes; prefine
theorem _root_.Px.git.hex_nibble.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.git.hex_nibble x0) (Px.git.hex_nibble x0) (Ok .none .none H) := by
  unfold _root_.git.hex_nibble Px.git.hex_nibble; prefine
theorem _root_.Px.git.pkt_line_decode_len.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.git.pkt_line_decode_len x0 x1 x2 x3) (Px.git.pkt_line_decode_len x0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.git.pkt_line_decode_len Px.git.pkt_line_decode_len; prefine
theorem _root_.Px.git.pkt_line_classify_len.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.git.pkt_line_classify_len x0) (Px.git.pkt_line_classify_len x0) (Ok .none .none H) := by
  unfold _root_.git.pkt_line_classify_len Px.git.pkt_line_classify_len; prefine
end Ref
