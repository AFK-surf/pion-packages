import Reps.Mlkem768
import Ref.MlkemCore
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.mlkem768.csubq.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mlkem768.csubq x0) (Px.mlkem768.csubq x0) (Ok .none .none H) := by
  unfold _root_.mlkem768.csubq Px.mlkem768.csubq; prefine
theorem _root_.Px.mlkem768.barrett_reduce.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mlkem768.barrett_reduce x0) (Px.mlkem768.barrett_reduce x0) (Ok .none .none H) := by
  unfold _root_.mlkem768.barrett_reduce Px.mlkem768.barrett_reduce; prefine
theorem _root_.Px.mlkem768.montgomery_reduce.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mlkem768.montgomery_reduce x0) (Px.mlkem768.montgomery_reduce x0) (Ok .none .none H) := by
  unfold _root_.mlkem768.montgomery_reduce Px.mlkem768.montgomery_reduce; prefine
theorem _root_.Px.mlkem768.fq_mul_mont.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mlkem768.fq_mul_mont x0 x1) (Px.mlkem768.fq_mul_mont x0 x1) (Ok .none .none H) := by
  unfold _root_.mlkem768.fq_mul_mont Px.mlkem768.fq_mul_mont; prefine
theorem _root_.Px.mlkem768.fq_add.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mlkem768.fq_add x0 x1) (Px.mlkem768.fq_add x0 x1) (Ok .none .none H) := by
  unfold _root_.mlkem768.fq_add Px.mlkem768.fq_add; prefine
theorem _root_.Px.mlkem768.fq_sub.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mlkem768.fq_sub x0 x1) (Px.mlkem768.fq_sub x0 x1) (Ok .none .none H) := by
  unfold _root_.mlkem768.fq_sub Px.mlkem768.fq_sub; prefine
theorem _root_.Px.mlkem768.fq_mul.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mlkem768.fq_mul x0 x1) (Px.mlkem768.fq_mul x0 x1) (Ok .none .none H) := by
  unfold _root_.mlkem768.fq_mul Px.mlkem768.fq_mul; prefine
theorem _root_.Px.mlkem768.compress_d.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mlkem768.compress_d x0 x1) (Px.mlkem768.compress_d x0 x1) (Ok .none .none H) := by
  unfold _root_.mlkem768.compress_d Px.mlkem768.compress_d; prefine
theorem _root_.Px.mlkem768.decompress_d.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mlkem768.decompress_d x0 x1) (Px.mlkem768.decompress_d x0 x1) (Ok .none .none H) := by
  unfold _root_.mlkem768.decompress_d Px.mlkem768.decompress_d; prefine
theorem _root_.Px.mlkem768.poly_ntt.ref {H : Heap} {F0 : Locs} {x0 : (Pion.FixedArray Aeneas.Std.I32)} {y0 : _} {F1 : Locs} {x1 : (Pion.ImmArray Aeneas.Std.I32)} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (d0_1 : F0.Disj F1) :
    Refines Γ H (_root_.mlkem768.poly_ntt x0 x1) (Px.mlkem768.poly_ntt y0 y1) (Ok F0 F0 H) := by
  unfold _root_.mlkem768.poly_ntt Px.mlkem768.poly_ntt; prefine
theorem _root_.Px.mlkem768.poly_inv_ntt.ref {H : Heap} {F0 : Locs} {x0 : (Pion.FixedArray Aeneas.Std.I32)} {y0 : _} {F1 : Locs} {x1 : (Pion.ImmArray Aeneas.Std.I32)} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (d0_1 : F0.Disj F1) :
    Refines Γ H (_root_.mlkem768.poly_inv_ntt x0 x1) (Px.mlkem768.poly_inv_ntt y0 y1) (Ok F0 F0 H) := by
  unfold _root_.mlkem768.poly_inv_ntt Px.mlkem768.poly_inv_ntt; prefine
theorem _root_.Px.mlkem768.poly_basemul_acc.ref {H : Heap} {F0 : Locs} {x0 : (Pion.FixedArray Aeneas.Std.I32)} {y0 : _} {F1 : Locs} {x1 : (Pion.FixedArray Aeneas.Std.I32)} {y1 : _} {F2 : Locs} {x2 : (Pion.FixedArray Aeneas.Std.I32)} {y2 : _} {F3 : Locs} {x3 : (Pion.ImmArray Aeneas.Std.I32)} {y3 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (h2 : H.rep F2 x2 y2) (h3 : H.rep F3 x3 y3) (d0_1 : F0.Disj F1) (d0_2 : F0.Disj F2) (d0_3 : F0.Disj F3) :
    Refines Γ H (_root_.mlkem768.poly_basemul_acc x0 x1 x2 x3) (Px.mlkem768.poly_basemul_acc y0 y1 y2 y3) (Ok F0 ((F0.or F1).or F2) H) := by
  unfold _root_.mlkem768.poly_basemul_acc Px.mlkem768.poly_basemul_acc; prefine
theorem _root_.Px.mlkem768.poly_add_assign.ref {H : Heap} {F0 : Locs} {x0 : (Pion.FixedArray Aeneas.Std.I32)} {y0 : _} {F1 : Locs} {x1 : (Pion.FixedArray Aeneas.Std.I32)} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (d0_1 : F0.Disj F1) :
    Refines Γ H (_root_.mlkem768.poly_add_assign x0 x1) (Px.mlkem768.poly_add_assign y0 y1) (Ok F0 (F0.or F1) H) := by
  unfold _root_.mlkem768.poly_add_assign Px.mlkem768.poly_add_assign; prefine
theorem _root_.Px.mlkem768.poly_rsub_assign.ref {H : Heap} {F0 : Locs} {x0 : (Pion.FixedArray Aeneas.Std.I32)} {y0 : _} {F1 : Locs} {x1 : (Pion.FixedArray Aeneas.Std.I32)} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (d0_1 : F0.Disj F1) :
    Refines Γ H (_root_.mlkem768.poly_rsub_assign x0 x1) (Px.mlkem768.poly_rsub_assign y0 y1) (Ok F0 F0 H) := by
  unfold _root_.mlkem768.poly_rsub_assign Px.mlkem768.poly_rsub_assign; prefine
theorem _root_.Px.mlkem768.poly_zero.ref {H : Heap} {F0 : Locs} {x0 : (Pion.FixedArray Aeneas.Std.I32)} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.mlkem768.poly_zero x0) (Px.mlkem768.poly_zero y0) (Ok F0 F0 H) := by
  unfold _root_.mlkem768.poly_zero Px.mlkem768.poly_zero; prefine
theorem _root_.Px.mlkem768.poly_compress.ref {H : Heap} {F0 : Locs} {x0 : (Pion.FixedArray Aeneas.Std.I32)} {y0 : _} {x1 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.mlkem768.poly_compress x0 x1) (Px.mlkem768.poly_compress y0 x1) (Ok F0 F0 H) := by
  unfold _root_.mlkem768.poly_compress Px.mlkem768.poly_compress; prefine
theorem _root_.Px.mlkem768.poly_decompress.ref {H : Heap} {F0 : Locs} {x0 : (Pion.FixedArray Aeneas.Std.I32)} {y0 : _} {x1 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.mlkem768.poly_decompress x0 x1) (Px.mlkem768.poly_decompress y0 x1) (Ok F0 F0 H) := by
  unfold _root_.mlkem768.poly_decompress Px.mlkem768.poly_decompress; prefine
theorem _root_.Px.mlkem768.byte_encode.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {F2 : Locs} {x2 : (Pion.FixedArray Aeneas.Std.I32)} {y2 : _} {x3 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0) (h2 : H.rep F2 x2 y2) (d0_2 : F0.Disj F2) :
    Refines Γ H (_root_.mlkem768.byte_encode x0 x1 x2 x3) (Px.mlkem768.byte_encode y0 x1 y2 x3) (Ok F0 F0 H) := by
  unfold _root_.mlkem768.byte_encode Px.mlkem768.byte_encode; prefine
theorem _root_.Px.mlkem768.byte_decode.ref {H : Heap} {F0 : Locs} {x0 : (Pion.FixedArray Aeneas.Std.I32)} {y0 : _} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (d0_1 : F0.Disj F1) :
    Refines Γ H (_root_.mlkem768.byte_decode x0 x1 x2 x3) (Px.mlkem768.byte_decode y0 y1 x2 x3) (Ok F0 F0 H) := by
  unfold _root_.mlkem768.byte_decode Px.mlkem768.byte_decode; prefine
theorem _root_.Px.mlkem768.byte_encode_12.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {F2 : Locs} {x2 : (Pion.FixedArray Aeneas.Std.I32)} {y2 : _} (h0 : H.rep F0 x0 y0) (h2 : H.rep F2 x2 y2) (d0_2 : F0.Disj F2) :
    Refines Γ H (_root_.mlkem768.byte_encode_12 x0 x1 x2) (Px.mlkem768.byte_encode_12 y0 x1 y2) (Ok F0 F0 H) := by
  unfold _root_.mlkem768.byte_encode_12 Px.mlkem768.byte_encode_12; prefine
theorem _root_.Px.mlkem768.byte_decode_12.ref {H : Heap} {F0 : Locs} {x0 : (Pion.FixedArray Aeneas.Std.I32)} {y0 : _} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (d0_1 : F0.Disj F1) :
    Refines Γ H (_root_.mlkem768.byte_decode_12 x0 x1 x2) (Px.mlkem768.byte_decode_12 y0 y1 x2) (Ok F0 (F0.or F1) H) := by
  unfold _root_.mlkem768.byte_decode_12 Px.mlkem768.byte_decode_12; prefine
theorem _root_.Px.mlkem768.check_ek_modulus.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.mlkem768.check_ek_modulus x0 x1) (Px.mlkem768.check_ek_modulus y0 x1) (Ok .none .none H) := by
  unfold _root_.mlkem768.check_ek_modulus Px.mlkem768.check_ek_modulus; prefine
theorem _root_.Px.mlkem768.poly_cbd2.ref {H : Heap} {F0 : Locs} {x0 : (Pion.FixedArray Aeneas.Std.I32)} {y0 : _} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (d0_1 : F0.Disj F1) :
    Refines Γ H (_root_.mlkem768.poly_cbd2 x0 x1 x2) (Px.mlkem768.poly_cbd2 y0 y1 x2) (Ok F0 (F0.or F1) H) := by
  unfold _root_.mlkem768.poly_cbd2 Px.mlkem768.poly_cbd2; prefine
theorem _root_.Px.mlkem768.rej_uniform.ref {H : Heap} {F0 : Locs} {x0 : (Pion.FixedArray Aeneas.Std.I32)} {y0 : _} {x1 : Aeneas.Std.I32} {F2 : Locs} {x2 : Pion.Bytes} {y2 : _} {x3 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0) (h2 : H.rep F2 x2 y2) (d0_2 : F0.Disj F2) :
    Refines Γ H (_root_.mlkem768.rej_uniform x0 x1 x2 x3) (Px.mlkem768.rej_uniform y0 x1 y2 x3) (Ok F0 F0 H) := by
  unfold _root_.mlkem768.rej_uniform Px.mlkem768.rej_uniform; prefine
theorem _root_.Px.mlkem768.ct_neq_mask.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {F2 : Locs} {x2 : Pion.Bytes} {y2 : _} {x3 : Aeneas.Std.I32} {x4 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0) (h2 : H.rep F2 x2 y2)  :
    Refines Γ H (_root_.mlkem768.ct_neq_mask x0 x1 x2 x3 x4) (Px.mlkem768.ct_neq_mask y0 x1 y2 x3 x4) (Ok .none .none H) := by
  unfold _root_.mlkem768.ct_neq_mask Px.mlkem768.ct_neq_mask; prefine
theorem _root_.Px.mlkem768.ct_select_bytes.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (d0_1 : F0.Disj F1) :
    Refines Γ H (_root_.mlkem768.ct_select_bytes x0 x1 x2 x3) (Px.mlkem768.ct_select_bytes y0 y1 x2 x3) (Ok F0 F0 H) := by
  unfold _root_.mlkem768.ct_select_bytes Px.mlkem768.ct_select_bytes; prefine
theorem _root_.Px.mlkem768.zeroize_bytes.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.mlkem768.zeroize_bytes x0) (Px.mlkem768.zeroize_bytes y0) (Ok F0 F0 H) := by
  unfold _root_.mlkem768.zeroize_bytes Px.mlkem768.zeroize_bytes; prefine
theorem _root_.Px.mlkem768.zeroize_poly.ref {H : Heap} {F0 : Locs} {x0 : (Pion.FixedArray Aeneas.Std.I32)} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.mlkem768.zeroize_poly x0) (Px.mlkem768.zeroize_poly y0) (Ok F0 F0 H) := by
  unfold _root_.mlkem768.zeroize_poly Px.mlkem768.zeroize_poly; prefine
end Ref
