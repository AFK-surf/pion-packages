import Reps.Asn1
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.asn1.tag_class_from_code.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.asn1.tag_class_from_code x0) (Px.asn1.tag_class_from_code x0) (Ok .none .none H) := by
  unfold _root_.asn1.tag_class_from_code Px.asn1.tag_class_from_code; prefine
theorem _root_.Px.asn1.decode_tag_class_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.asn1.decode_tag_class_byte x0) (Px.asn1.decode_tag_class_byte x0) (Ok .none .none H) := by
  unfold _root_.asn1.decode_tag_class_byte Px.asn1.decode_tag_class_byte; prefine
theorem _root_.Px.asn1.decode_tag_constructed_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.asn1.decode_tag_constructed_byte x0) (Px.asn1.decode_tag_constructed_byte x0) (Ok .none .none H) := by
  unfold _root_.asn1.decode_tag_constructed_byte Px.asn1.decode_tag_constructed_byte; prefine
theorem _root_.Px.asn1.decode_tag_low_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.asn1.decode_tag_low_byte x0) (Px.asn1.decode_tag_low_byte x0) (Ok .none .none H) := by
  unfold _root_.asn1.decode_tag_low_byte Px.asn1.decode_tag_low_byte; prefine
theorem _root_.Px.asn1.is_canonical_der_int_pair.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.asn1.is_canonical_der_int_pair x0 x1) (Px.asn1.is_canonical_der_int_pair x0 x1) (Ok .none .none H) := by
  unfold _root_.asn1.is_canonical_der_int_pair Px.asn1.is_canonical_der_int_pair; prefine
theorem _root_.Px.asn1.is_valid_bit_string_padding.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.asn1.is_valid_bit_string_padding x0 x1 x2) (Px.asn1.is_valid_bit_string_padding x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.asn1.is_valid_bit_string_padding Px.asn1.is_valid_bit_string_padding; prefine
theorem _root_.Px.asn1.der_length_encoded_size.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.asn1.der_length_encoded_size x0) (Px.asn1.der_length_encoded_size x0) (Ok .none .none H) := by
  unfold _root_.asn1.der_length_encoded_size Px.asn1.der_length_encoded_size; prefine
theorem _root_.Px.asn1.tag_class_code.ref {H : Heap} {x0 : _root_.asn1.TagClass}   :
    Refines Γ H (_root_.asn1.tag_class_code x0) (Px.asn1.tag_class_code x0) (Ok .none .none H) := by
  unfold _root_.asn1.tag_class_code Px.asn1.tag_class_code; prefine
theorem _root_.Px.asn1.encode_tag_first_byte.ref {H : Heap} {x0 : _root_.asn1.TagClass} {x1 : Bool} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.asn1.encode_tag_first_byte x0 x1 x2) (Px.asn1.encode_tag_first_byte x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.asn1.encode_tag_first_byte Px.asn1.encode_tag_first_byte; prefine
theorem _root_.Px.asn1.is_leap_year.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.asn1.is_leap_year x0) (Px.asn1.is_leap_year x0) (Ok .none .none H) := by
  unfold _root_.asn1.is_leap_year Px.asn1.is_leap_year; prefine
theorem _root_.Px.asn1.days_in_month.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.asn1.days_in_month x0 x1) (Px.asn1.days_in_month x0 x1) (Ok .none .none H) := by
  unfold _root_.asn1.days_in_month Px.asn1.days_in_month; prefine
end Ref
