/- Models of functions of the package `flate`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Flate
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace flate

/-- `fn:flate::adler32_pack` -/
def adler32_pack (s1 : _root_.Aeneas.Std.U32) (s2 : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U32 := do
  let __t ← _root_.Pion.U32.shl s2 16#u32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.U32.bor __t s1)

/-- `fn:flate::huff_direct_entry` -/
def huff_direct_entry (sym : _root_.Aeneas.Std.I32) (bits : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl sym 5#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor __t bits)

/-- `fn:flate::huff_subtable_entry` -/
def huff_subtable_entry (sub_off : _root_.Aeneas.Std.I32) (sub_bits : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.shl sub_off 5#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor (_root_.Pion.I32.bor __t 16#i32) sub_bits)

/-- `fn:flate::zlib_flevel` -/
def zlib_flevel (level : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if level <= 1#i32 then 0#i32 else (if level <= 5#i32 then 1#i32 else (if level = 6#i32 then 2#i32 else 3#i32)))

/-- `fn:flate::zlib_compute_flg` -/
def zlib_compute_flg (cmf : _root_.Aeneas.Std.I32) (flevel : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let base_flg ← _root_.Pion.I32.shl flevel 6#i32
  let rem ← _root_.Pion.I32.rem (_root_.Pion.I32.add (_root_.Pion.I32.mul cmf 256#i32) base_flg) 31#i32
  let __t_2 := base_flg
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add __t_2 (if rem = 0#i32 then 0#i32 else (_root_.Pion.I32.sub 31#i32 rem)))

/-- `fn:flate::zlib_check_header` -/
def zlib_check_header (cmf : _root_.Aeneas.Std.I32) (flg : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.Pion.I32.rem (_root_.Pion.I32.add (_root_.Pion.I32.mul cmf 256#i32) flg) 31#i32
  if __t ≠ 0#i32 then
    _root_.Aeneas.Std.Result.ok 1#i32
  else
    let cm := (_root_.Pion.I32.band cmf 15#i32)
    let __t_1 ← _root_.Pion.I32.shr cmf 4#i32
    let cinfo := (_root_.Pion.I32.band __t_1 15#i32)
    if cm ≠ 8#i32 then
      _root_.Aeneas.Std.Result.ok 2#i32
    else
      if cinfo > 7#i32 then
        _root_.Aeneas.Std.Result.ok 3#i32
      else
        _root_.Aeneas.Std.Result.ok 0#i32

end flate
