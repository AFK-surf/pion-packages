/- Models of functions of the package `asn1`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Asn1
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace asn1

/-- Pion `asn1::TagClass`. -/
abbrev TagClass := _root_.Pt.asn1.TagClass
@[match_pattern] abbrev TagClass.Universal := @_root_.Pt.asn1.TagClass.Universal
@[match_pattern] abbrev TagClass.Application := @_root_.Pt.asn1.TagClass.Application
@[match_pattern] abbrev TagClass.ContextSpecific := @_root_.Pt.asn1.TagClass.ContextSpecific
@[match_pattern] abbrev TagClass.Private := @_root_.Pt.asn1.TagClass.Private
deriving instance _root_.BEq for _root_.Pt.asn1.TagClass
instance : _root_.Pion.Eq TagClass := { toBEq := _root_.inferInstance }

/-- `fn:asn1::tag_class_from_code` -/
def tag_class_from_code (code : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.asn1.TagClass := do
  _root_.Aeneas.Std.Result.ok (if code = 0#i32 then _root_.asn1.TagClass.Universal else (if code = 1#i32 then _root_.asn1.TagClass.Application else (if code = 2#i32 then _root_.asn1.TagClass.ContextSpecific else _root_.asn1.TagClass.Private)))

/-- `fn:asn1::decode_tag_class_byte` -/
def decode_tag_class_byte (b0 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.asn1.TagClass := do
  let __t ← _root_.Pion.I32.shr b0 6#i32
  let __t_1 ← _root_.asn1.tag_class_from_code (_root_.Pion.I32.band __t 3#i32)
  _root_.Aeneas.Std.Result.ok __t_1

/-- `fn:asn1::decode_tag_constructed_byte` -/
def decode_tag_constructed_byte (b0 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Pion.I32.band b0 32#i32) != 0#i32)

/-- `fn:asn1::decode_tag_low_byte` -/
def decode_tag_low_byte (b0 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.band b0 31#i32)

/-- `fn:asn1::is_canonical_der_int_pair` -/
def is_canonical_der_int_pair (b0 : _root_.Aeneas.Std.I32) (b1 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (if ((b0 == 0#i32) && ((_root_.Pion.I32.band b1 128#i32) == 0#i32)) then _root_.Bool.false else (if ((b0 == 255#i32) && ((_root_.Pion.I32.band b1 128#i32) != 0#i32)) then _root_.Bool.false else _root_.Bool.true))

/-- `fn:asn1::is_valid_bit_string_padding` -/
def is_valid_bit_string_padding (data_len : _root_.Aeneas.Std.I32) (unused_bits : _root_.Aeneas.Std.I32) (last_byte : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if ((_root_.Decidable.decide (unused_bits < 0#i32)) || (_root_.Decidable.decide (unused_bits > 7#i32))) then
    _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    if data_len = 0#i32 then
      _root_.Aeneas.Std.Result.ok (unused_bits == 0#i32)
    else
      if unused_bits = 0#i32 then
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
      else
        let __t ← _root_.Pion.I32.shl 1#i32 unused_bits
        let mask := (_root_.Pion.I32.sub __t 1#i32)
        _root_.Aeneas.Std.Result.ok ((_root_.Pion.I32.band last_byte mask) == 0#i32)

/-- `fn:asn1::der_length_encoded_size` -/
def der_length_encoded_size (len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if len < 128#i32 then 1#i32 else (if len <= 255#i32 then 2#i32 else (if len <= 65535#i32 then 3#i32 else (if len <= 16777215#i32 then 4#i32 else 5#i32))))

/-- `fn:asn1::tag_class_code` -/
def tag_class_code (c : _root_.asn1.TagClass) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  match c with
  | .Universal =>
    _root_.Aeneas.Std.Result.ok 0#i32
  | .Application =>
    _root_.Aeneas.Std.Result.ok 1#i32
  | .ContextSpecific =>
    _root_.Aeneas.Std.Result.ok 2#i32
  | .Private =>
    _root_.Aeneas.Std.Result.ok 3#i32

/-- `fn:asn1::encode_tag_first_byte` -/
def encode_tag_first_byte (cls : _root_.asn1.TagClass) (constructed : _root_.Bool) (num : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.asn1.tag_class_code cls
  let __t_1 ← _root_.Pion.I32.shl __t 6#i32
  let __t_2 := __t_1
  let «prefix» := (_root_.Pion.I32.bor __t_2 (if constructed then 32#i32 else 0#i32))
  let low := (if num < 31#i32 then (_root_.Pion.I32.band num 31#i32) else 31#i32)
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor «prefix» low)

/-- `fn:asn1::is_leap_year` -/
def is_leap_year (year : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.Pion.I32.rem year 4#i32
  let __t_2 ← do
    if __t = 0#i32 then
      let __t_1 ← _root_.Pion.I32.rem year 100#i32
      _root_.Aeneas.Std.Result.ok (__t_1 != 0#i32)
    else
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  if __t_2 then
    _root_.Aeneas.Std.Result.ok _root_.Bool.true
  else
    let __t_3 ← _root_.Pion.I32.rem year 400#i32
    _root_.Aeneas.Std.Result.ok (__t_3 == 0#i32)

/-- `fn:asn1::days_in_month` -/
def days_in_month (year : _root_.Aeneas.Std.I32) (month : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if (((((((month == 1#i32) || (month == 3#i32)) || (month == 5#i32)) || (month == 7#i32)) || (month == 8#i32)) || (month == 10#i32)) || (month == 12#i32)) then
    _root_.Aeneas.Std.Result.ok 31#i32
  else
    if ((((month == 4#i32) || (month == 6#i32)) || (month == 9#i32)) || (month == 11#i32)) then
      _root_.Aeneas.Std.Result.ok 30#i32
    else
      if month = 2#i32 then
        let __t ← _root_.asn1.is_leap_year year
        _root_.Aeneas.Std.Result.ok (if __t then 29#i32 else 28#i32)
      else
        _root_.Aeneas.Std.Result.ok 0#i32

end asn1
