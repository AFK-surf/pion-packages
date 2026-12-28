/- Models of functions of the package `regex`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Regex
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace regex

/-- Pion `regex::CharRange`. -/
abbrev CharRange := _root_.Pt.regex.CharRange
@[match_pattern] abbrev CharRange.mk := @_root_.Pt.regex.CharRange.mk

/-- Pion `regex::LookKind`. -/
abbrev LookKind := _root_.Pt.regex.LookKind
@[match_pattern] abbrev LookKind.StartText := @_root_.Pt.regex.LookKind.StartText
@[match_pattern] abbrev LookKind.EndText := @_root_.Pt.regex.LookKind.EndText
@[match_pattern] abbrev LookKind.StartLine := @_root_.Pt.regex.LookKind.StartLine
@[match_pattern] abbrev LookKind.EndLine := @_root_.Pt.regex.LookKind.EndLine
@[match_pattern] abbrev LookKind.WordBoundaryAscii := @_root_.Pt.regex.LookKind.WordBoundaryAscii
@[match_pattern] abbrev LookKind.NotWordBoundaryAscii := @_root_.Pt.regex.LookKind.NotWordBoundaryAscii
@[match_pattern] abbrev LookKind.WordBoundaryUnicode := @_root_.Pt.regex.LookKind.WordBoundaryUnicode
@[match_pattern] abbrev LookKind.NotWordBoundaryUnicode := @_root_.Pt.regex.LookKind.NotWordBoundaryUnicode
deriving instance _root_.BEq for _root_.Pt.regex.LookKind
instance : _root_.Pion.Eq LookKind := { toBEq := _root_.inferInstance }

/-- `fn:regex::dfa_look_holds` -/
def dfa_look_holds (lk : _root_.regex.LookKind) (at_start_text : _root_.Bool) (at_start_line : _root_.Bool) (prev_is_word : _root_.Bool) (next_is_nl : _root_.Bool) (next_is_word : _root_.Bool) (at_eoi : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  match lk with
  | .StartText =>
    _root_.Aeneas.Std.Result.ok at_start_text
  | .StartLine =>
    _root_.Aeneas.Std.Result.ok at_start_line
  | .EndText =>
    _root_.Aeneas.Std.Result.ok at_eoi
  | .EndLine =>
    _root_.Aeneas.Std.Result.ok (at_eoi || next_is_nl)
  | .WordBoundaryAscii =>
    _root_.Aeneas.Std.Result.ok (prev_is_word != next_is_word)
  | .WordBoundaryUnicode =>
    _root_.Aeneas.Std.Result.ok (prev_is_word != next_is_word)
  | .NotWordBoundaryAscii =>
    _root_.Aeneas.Std.Result.ok (prev_is_word == next_is_word)
  | .NotWordBoundaryUnicode =>
    _root_.Aeneas.Std.Result.ok (prev_is_word == next_is_word)

/-- `fn:regex::reverse_look_kind` -/
def reverse_look_kind (lk : _root_.regex.LookKind) :
    _root_.Aeneas.Std.Result _root_.regex.LookKind := do
  match lk with
  | .StartText =>
    _root_.Aeneas.Std.Result.ok _root_.regex.LookKind.EndText
  | .EndText =>
    _root_.Aeneas.Std.Result.ok _root_.regex.LookKind.StartText
  | .StartLine =>
    _root_.Aeneas.Std.Result.ok _root_.regex.LookKind.EndLine
  | .EndLine =>
    _root_.Aeneas.Std.Result.ok _root_.regex.LookKind.StartLine
  | other =>
    _root_.Aeneas.Std.Result.ok other

/-- `fn:regex::onepass_can_compile` -/
def onepass_can_compile (has_look : _root_.Bool) (num_captures : _root_.Aeneas.Std.I32) (num_nfa : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((((!has_look) && (_root_.Decidable.decide (num_captures >= 1#i32))) && (_root_.Decidable.decide (num_captures <= 31#i32))) && (_root_.Decidable.decide (num_nfa <= 512#i32)))

/-- `fn:regex::onepass_mask_add_slot` -/
def onepass_mask_add_slot (mask : _root_.Aeneas.Std.I64) (slot : _root_.Aeneas.Std.I32) (nslots : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  if (((_root_.Decidable.decide (slot >= 0#i32)) && (_root_.Decidable.decide (slot < nslots))) && (_root_.Decidable.decide (slot < 63#i32))) then
    let __t ← _root_.Pion.I64.shl_i32 1#i64 slot
    _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.bor mask __t)
  else
    _root_.Aeneas.Std.Result.ok mask

/-- `fn:regex::is_regex_ws_byte` -/
def is_regex_ws_byte (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((((((b == 32#i32) || (b == 9#i32)) || (b == 10#i32)) || (b == 13#i32)) || (b == 12#i32)) || (b == 11#i32))

/-- `fn:regex::hex_val` -/
def hex_val (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (b >= 48#i32)) && (_root_.Decidable.decide (b <= 57#i32))) then (_root_.Pion.I32.sub b 48#i32) else (if ((_root_.Decidable.decide (b >= 65#i32)) && (_root_.Decidable.decide (b <= 70#i32))) then (_root_.Pion.I32.add (_root_.Pion.I32.sub b 65#i32) 10#i32) else (if ((_root_.Decidable.decide (b >= 97#i32)) && (_root_.Decidable.decide (b <= 102#i32))) then (_root_.Pion.I32.add (_root_.Pion.I32.sub b 97#i32) 10#i32) else (-1)#i32)))

/-- `fn:regex::pike_look_holds` -/
def pike_look_holds (kind : _root_.regex.LookKind) (pos : _root_.Aeneas.Std.I32) (text_len : _root_.Aeneas.Std.I32) (prev_byte : _root_.Aeneas.Std.I32) (next_byte : _root_.Aeneas.Std.I32) (at_char_boundary : _root_.Bool) (prev_is_word : _root_.Bool) (next_is_word : _root_.Bool) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  match kind with
  | .StartText =>
    _root_.Aeneas.Std.Result.ok (pos == 0#i32)
  | .EndText =>
    _root_.Aeneas.Std.Result.ok (pos == text_len)
  | .StartLine =>
    _root_.Aeneas.Std.Result.ok ((pos == 0#i32) || (prev_byte == 10#i32))
  | .EndLine =>
    _root_.Aeneas.Std.Result.ok ((pos == text_len) || (next_byte == 10#i32))
  | .WordBoundaryAscii =>
    _root_.Aeneas.Std.Result.ok (at_char_boundary && (prev_is_word != next_is_word))
  | .WordBoundaryUnicode =>
    _root_.Aeneas.Std.Result.ok (at_char_boundary && (prev_is_word != next_is_word))
  | .NotWordBoundaryAscii =>
    _root_.Aeneas.Std.Result.ok (at_char_boundary && (prev_is_word == next_is_word))
  | .NotWordBoundaryUnicode =>
    _root_.Aeneas.Std.Result.ok (at_char_boundary && (prev_is_word == next_is_word))

/-- `fn:regex::is_regex_meta_byte` -/
def is_regex_meta_byte (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((((((((((((((((((b == 92#i32) || (b == 46#i32)) || (b == 43#i32)) || (b == 42#i32)) || (b == 63#i32)) || (b == 40#i32)) || (b == 41#i32)) || (b == 124#i32)) || (b == 91#i32)) || (b == 93#i32)) || (b == 123#i32)) || (b == 125#i32)) || (b == 94#i32)) || (b == 36#i32)) || (b == 35#i32)) || (b == 38#i32)) || (b == 45#i32)) || (b == 126#i32))

/-- `fn:regex::captures_slot_valid` -/
def captures_slot_valid (idx : _root_.Aeneas.Std.I32) (slots_len : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if idx >= 0#i32 then
    let __t ← _root_.Pion.I32.div slots_len 2#i32
    _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (idx < __t))
  else
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

/-- `fn:regex::is_utf8_cont_byte` -/
def is_utf8_cont_byte (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Pion.I32.band b 192#i32) == 128#i32)

/-- `fn:regex::char_range_le` -/
def char_range_le (a : _root_.regex.CharRange) (b : _root_.regex.CharRange) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (a.lo < b.lo)) || ((a.lo == b.lo) && (_root_.Decidable.decide (a.hi <= b.hi))))

/-- `fn:regex::char_range_intersect` -/
def char_range_intersect (a : _root_.regex.CharRange) (b : _root_.regex.CharRange) :
    _root_.Aeneas.Std.Result _root_.regex.CharRange := do
  let lo := (if a.lo > b.lo then a.lo else b.lo)
  let hi := (if a.hi < b.hi then a.hi else b.hi)
  _root_.Aeneas.Std.Result.ok (_root_.regex.CharRange.mk lo hi)

/-- `fn:regex::char_range_can_merge` -/
def char_range_can_merge (cur : _root_.regex.CharRange) (r : _root_.regex.CharRange) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (cur.hi >= 2147483647#i32)) || (_root_.Decidable.decide (r.lo <= (_root_.Pion.I32.add cur.hi 1#i32))))

/-- `fn:regex::char_range_merge` -/
def char_range_merge (cur : _root_.regex.CharRange) (r : _root_.regex.CharRange) :
    _root_.Aeneas.Std.Result _root_.regex.CharRange := do
  let hi := (if r.hi > cur.hi then r.hi else cur.hi)
  _root_.Aeneas.Std.Result.ok (_root_.regex.CharRange.mk cur.lo hi)

end regex
