/- Models of functions of the package `fts`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Fts
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace fts

/-- `fn:fts::hit_tiebreak_cmp` -/
def hit_tiebreak_cmp (ok1 : _root_.Aeneas.Std.I64) (id1 : _root_.Aeneas.Std.I64) (ok2 : _root_.Aeneas.Std.I64) (id2 : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ok1 > ok2 then (-1)#i32 else (if ok1 < ok2 then 1#i32 else (if id1 < id2 then (-1)#i32 else (if id1 > id2 then 1#i32 else 0#i32))))

/-- `fn:fts::snippet_normalize_ws` -/
def snippet_normalize_ws (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if (((c == 10#i32) || (c == 13#i32)) || (c == 9#i32)) then 32#i32 else c)

/-- `fn:fts::snippet_context_before` -/
def snippet_context_before (max_chars : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if max_chars > 32#i32 then
    _root_.Aeneas.Std.Result.ok 16#i32
  else
    let __t ← _root_.Pion.I32.div max_chars 4#i32
    _root_.Aeneas.Std.Result.ok __t

/-- `fn:fts::snippet_win_end` -/
def snippet_win_end (win_start : _root_.Aeneas.Std.I32) (total_cps : _root_.Aeneas.Std.I32) (max_chars : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if max_chars < (_root_.Pion.I32.sub total_cps win_start) then (_root_.Pion.I32.add win_start max_chars) else total_cps)

/-- `fn:fts::snippet_range_gt` -/
def snippet_range_gt (a0 : _root_.Aeneas.Std.I32) (a1 : _root_.Aeneas.Std.I32) (b0 : _root_.Aeneas.Std.I32) (b1 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (a0 > b0)) || ((a0 == b0) && (_root_.Decidable.decide (a1 > b1))))

/-- `fn:fts::is_cjk_cp` -/
def is_cjk_cp (v : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if ((((_root_.Decidable.decide (v >= 12441#i32)) && (_root_.Decidable.decide (v <= 12444#i32))) || (v == 12448#i32)) || (v == 12539#i32)) then
    _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    _root_.Aeneas.Std.Result.ok (((((((((_root_.Decidable.decide (v >= 13312#i32)) && (_root_.Decidable.decide (v <= 19903#i32))) || ((_root_.Decidable.decide (v >= 19968#i32)) && (_root_.Decidable.decide (v <= 40959#i32)))) || ((_root_.Decidable.decide (v >= 63744#i32)) && (_root_.Decidable.decide (v <= 64255#i32)))) || ((_root_.Decidable.decide (v >= 131072#i32)) && (_root_.Decidable.decide (v <= 196607#i32)))) || ((_root_.Decidable.decide (v >= 12352#i32)) && (_root_.Decidable.decide (v <= 12543#i32)))) || ((_root_.Decidable.decide (v >= 12784#i32)) && (_root_.Decidable.decide (v <= 12799#i32)))) || ((_root_.Decidable.decide (v >= 44032#i32)) && (_root_.Decidable.decide (v <= 55215#i32)))) || ((_root_.Decidable.decide (v >= 4352#i32)) && (_root_.Decidable.decide (v <= 4607#i32))))

/-- `fn:fts::is_ascii_word_cp` -/
def is_ascii_word_cp (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((((_root_.Decidable.decide (c >= 97#i32)) && (_root_.Decidable.decide (c <= 122#i32))) || ((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 90#i32)))) || ((_root_.Decidable.decide (c >= 48#i32)) && (_root_.Decidable.decide (c <= 57#i32)))) || (c == 95#i32))

/-- `fn:fts::sanitize_scalar` -/
def sanitize_scalar (cp : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if (((_root_.Decidable.decide (cp < 0#i32)) || (_root_.Decidable.decide (cp > 1114111#i32))) || ((_root_.Decidable.decide (cp >= 55296#i32)) && (_root_.Decidable.decide (cp <= 57343#i32)))) then 65533#i32 else cp)

/-- `fn:fts::cp_utf8_len` -/
def cp_utf8_len (cp : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let v ← _root_.fts.sanitize_scalar cp
  _root_.Aeneas.Std.Result.ok (if v < 128#i32 then 1#i32 else (if v < 2048#i32 then 2#i32 else (if v < 65536#i32 then 3#i32 else 4#i32)))

/-- `fn:fts::fold_greek_cyrillic` -/
def fold_greek_cyrillic (v : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if v = 902#i32 then 940#i32 else (if ((_root_.Decidable.decide (v >= 904#i32)) && (_root_.Decidable.decide (v <= 906#i32))) then (_root_.Pion.I32.add v 37#i32) else (if v = 908#i32 then 972#i32 else (if ((_root_.Decidable.decide (v >= 910#i32)) && (_root_.Decidable.decide (v <= 911#i32))) then (_root_.Pion.I32.add v 63#i32) else (if (((_root_.Decidable.decide (v >= 913#i32)) && (_root_.Decidable.decide (v <= 937#i32))) && (v != 930#i32)) then (_root_.Pion.I32.add v 32#i32) else (if v = 962#i32 then 963#i32 else (if ((_root_.Decidable.decide (v >= 940#i32)) && (_root_.Decidable.decide (v <= 974#i32))) then v else (if ((_root_.Decidable.decide (v >= 1040#i32)) && (_root_.Decidable.decide (v <= 1071#i32))) then (_root_.Pion.I32.add v 32#i32) else (if ((_root_.Decidable.decide (v >= 1024#i32)) && (_root_.Decidable.decide (v <= 1039#i32))) then (_root_.Pion.I32.add v 80#i32) else (if ((_root_.Decidable.decide (v >= 1072#i32)) && (_root_.Decidable.decide (v <= 1119#i32))) then v else (-1)#i32))))))))))

/-- `fn:fts::fold_ascii_cp` -/
def fold_ascii_cp (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (c >= 65#i32)) && (_root_.Decidable.decide (c <= 90#i32))) then (_root_.Pion.I32.add c 32#i32) else c)

end fts
