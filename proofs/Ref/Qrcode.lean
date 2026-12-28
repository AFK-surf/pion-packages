import Reps.Qrcode
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.qrcode.kanji_value.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.qrcode.kanji_value x0 x1) (Px.qrcode.kanji_value x0 x1) (Ok .none .none H) := by
  unfold _root_.qrcode.kanji_value Px.qrcode.kanji_value; prefine
theorem _root_.Px.qrcode.kanji_from_value.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.qrcode.kanji_from_value x0) (Px.qrcode.kanji_from_value x0) (Ok .none .none H) := by
  unfold _root_.qrcode.kanji_from_value Px.qrcode.kanji_from_value; prefine
theorem _root_.Px.qrcode.ceil_sixths.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.qrcode.ceil_sixths x0) (Px.qrcode.ceil_sixths x0) (Ok .none .none H) := by
  unfold _root_.qrcode.ceil_sixths Px.qrcode.ceil_sixths; prefine
theorem _root_.Px.qrcode.raw_data_modules.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.qrcode.raw_data_modules x0) (Px.qrcode.raw_data_modules x0) (Ok .none .none H) := by
  unfold _root_.qrcode.raw_data_modules Px.qrcode.raw_data_modules; prefine
theorem _root_.Px.qrcode.total_codewords.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.qrcode.total_codewords x0) (Px.qrcode.total_codewords x0) (Ok .none .none H) := by
  unfold _root_.qrcode.total_codewords Px.qrcode.total_codewords; prefine
theorem _root_.Px.qrcode.char_count_bits.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : _root_.qrcode.Mode}   :
    Refines Γ H (_root_.qrcode.char_count_bits x0 x1) (Px.qrcode.char_count_bits x0 x1) (Ok .none .none H) := by
  unfold _root_.qrcode.char_count_bits Px.qrcode.char_count_bits; prefine
end Ref
