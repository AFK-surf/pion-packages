import Reps.Hpke
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.hpke.max_bytes_len.eq_pure : Px.hpke.max_bytes_len = pure _root_.hpke.max_bytes_len := by
  first | rfl | (unfold Px.hpke.max_bytes_len _root_.hpke.max_bytes_len; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.hpke.next_sequence.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.hpke.next_sequence x0) (Px.hpke.next_sequence x0) (Ok .none .none H) := by
  unfold _root_.hpke.next_sequence Px.hpke.next_sequence; prefine
theorem _root_.Px.hpke.nonce_byte.ref {H : Heap} {x0 : Aeneas.Std.U8} {x1 : Aeneas.Std.U64} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.hpke.nonce_byte x0 x1 x2) (Px.hpke.nonce_byte x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.hpke.nonce_byte Px.hpke.nonce_byte; prefine
theorem _root_.Px.hpke.message_nonce.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.U64} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.hpke.message_nonce x0 x1) (Px.hpke.message_nonce y0 x1) (Ok .none .none H) := by
  unfold _root_.hpke.message_nonce Px.hpke.message_nonce; prefine
theorem _root_.Px.hpke.put_bytes.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {F2 : Locs} {x2 : Pion.Bytes} {y2 : _} (h0 : H.rep F0 x0 y0) (h2 : H.rep F2 x2 y2) (d0_2 : F0.Disj F2) :
    Refines Γ H (_root_.hpke.put_bytes x0 x1 x2) (Px.hpke.put_bytes y0 x1 y2) (Ok F0 F0 H) := by
  unfold _root_.hpke.put_bytes Px.hpke.put_bytes; prefine
theorem _root_.Px.hpke.add_len.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.hpke.add_len x0 x1) (Px.hpke.add_len x0 x1) (Ok .none .none H) := by
  unfold _root_.hpke.add_len Px.hpke.add_len; prefine
theorem _root_.Px.hpke.labeled_input.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} {F2 : Locs} {x2 : Pion.Bytes} {y2 : _} {F3 : Locs} {x3 : Pion.Bytes} {y3 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (h2 : H.rep F2 x2 y2) (h3 : H.rep F3 x3 y3)  :
    Refines Γ H (_root_.hpke.labeled_input x0 x1 x2 x3) (Px.hpke.labeled_input y0 y1 y2 y3) (Ok .none .none H) := by
  unfold _root_.hpke.labeled_input Px.hpke.labeled_input; prefine
theorem _root_.Px.hpke.export_len_ok.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.hpke.export_len_ok x0) (Px.hpke.export_len_ok x0) (Ok .none .none H) := by
  unfold _root_.hpke.export_len_ok Px.hpke.export_len_ok; prefine
theorem _root_.Px.hpke.aead_key_len.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.hpke.aead_key_len x0) (Px.hpke.aead_key_len x0) (Ok .none .none H) := by
  unfold _root_.hpke.aead_key_len Px.hpke.aead_key_len; prefine
theorem _root_.Px.hpke.suite_supported.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.hpke.suite_supported x0 x1 x2) (Px.hpke.suite_supported x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.hpke.suite_supported Px.hpke.suite_supported; prefine
end Ref
