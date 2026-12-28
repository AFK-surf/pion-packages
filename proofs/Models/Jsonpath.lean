/- Models of functions of the package `jsonpath`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Jsonpath
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace jsonpath

/-- `fn:jsonpath::rfc9535_normalize_index` -/
def rfc9535_normalize_index (idx : _root_.Aeneas.Std.I64) (len : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  _root_.Aeneas.Std.Result.ok (if idx >= 0#i64 then idx else (_root_.Pion.I64.add len idx))

/-- `fn:jsonpath::rfc9535_default_slice_start` -/
def rfc9535_default_slice_start (len : _root_.Aeneas.Std.I64) (step : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  _root_.Aeneas.Std.Result.ok (if step >= 0#i64 then 0#i64 else (_root_.Pion.I64.sub len 1#i64))

/-- `fn:jsonpath::rfc9535_default_slice_end` -/
def rfc9535_default_slice_end (len : _root_.Aeneas.Std.I64) (step : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  _root_.Aeneas.Std.Result.ok (if step >= 0#i64 then len else (_root_.Pion.I64.sub (_root_.Pion.I64.neg len) 1#i64))

/-- `fn:jsonpath::rfc9535_clamp_pos_slice` -/
def rfc9535_clamp_pos_slice (n : _root_.Aeneas.Std.I64) (len : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  _root_.Aeneas.Std.Result.ok (if n < 0#i64 then 0#i64 else (if n > len then len else n))

/-- `fn:jsonpath::rfc9535_clamp_neg_slice` -/
def rfc9535_clamp_neg_slice (n : _root_.Aeneas.Std.I64) (len : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  _root_.Aeneas.Std.Result.ok (if n < (-1)#i64 then (-1)#i64 else (if n > (_root_.Pion.I64.sub len 1#i64) then (_root_.Pion.I64.sub len 1#i64) else n))

/-- `fn:jsonpath::is_rfc9535_ws` -/
def is_rfc9535_ws (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((((b == 32#i32) || (b == 9#i32)) || (b == 10#i32)) || (b == 13#i32))

/-- `fn:jsonpath::is_name_first` -/
def is_name_first (cp : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((((((_root_.Decidable.decide (cp >= 65#i32)) && (_root_.Decidable.decide (cp <= 90#i32))) || ((_root_.Decidable.decide (cp >= 97#i32)) && (_root_.Decidable.decide (cp <= 122#i32)))) || (cp == 95#i32)) || ((_root_.Decidable.decide (cp >= 128#i32)) && (_root_.Decidable.decide (cp <= 55295#i32)))) || ((_root_.Decidable.decide (cp >= 57344#i32)) && (_root_.Decidable.decide (cp <= 1114111#i32))))

/-- `fn:jsonpath::is_name_char` -/
def is_name_char (cp : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.jsonpath.is_name_first cp
  _root_.Aeneas.Std.Result.ok (__t || ((_root_.Decidable.decide (cp >= 48#i32)) && (_root_.Decidable.decide (cp <= 57#i32))))

/-- `fn:jsonpath::rfc9535_ijson_step_overflow` -/
def rfc9535_ijson_step_overflow (acc : _root_.Aeneas.Std.I64) (d : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.Pion.I64.div (_root_.Pion.I64.sub 9007199254740991#i64 d) 10#i64
  _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (acc > __t))

end jsonpath
