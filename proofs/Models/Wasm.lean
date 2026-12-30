/- Models of functions of the package `wasm`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Wasm
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace wasm

/-- Pion `wasm::Limits`. -/
abbrev Limits := _root_.Pt.wasm.Limits
@[match_pattern] abbrev Limits.mk := @_root_.Pt.wasm.Limits.mk

@[match_pattern] abbrev _root_.Pt.wasm.ValType.I64 := @_root_.Pt.wasm.ValType.I64_
@[match_pattern] abbrev _root_.Pt.wasm.ValType.I32 := @_root_.Pt.wasm.ValType.I32_
/-- Pion `wasm::ValType`. -/
abbrev ValType := _root_.Pt.wasm.ValType
@[match_pattern] abbrev ValType.I32 := @_root_.Pt.wasm.ValType.I32_
@[match_pattern] abbrev ValType.I64 := @_root_.Pt.wasm.ValType.I64_
@[match_pattern] abbrev ValType.F32 := @_root_.Pt.wasm.ValType.F32
@[match_pattern] abbrev ValType.F64 := @_root_.Pt.wasm.ValType.F64
@[match_pattern] abbrev ValType.V128 := @_root_.Pt.wasm.ValType.V128
@[match_pattern] abbrev ValType.FuncRef := @_root_.Pt.wasm.ValType.FuncRef
@[match_pattern] abbrev ValType.ExternRef := @_root_.Pt.wasm.ValType.ExternRef
deriving instance _root_.BEq for _root_.Pt.wasm.ValType
instance : _root_.Pion.Eq ValType := { toBEq := _root_.inferInstance }

/-- `fn:wasm::section_order_rank` -/
def section_order_rank (id : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t_1 := id
  if __t_1 = 1#i32 then
    _root_.Aeneas.Std.Result.ok 1#i32
  else
    let __t_3 := id
    if __t_3 = 2#i32 then
      _root_.Aeneas.Std.Result.ok 2#i32
    else
      let __t_5 := id
      if __t_5 = 3#i32 then
        _root_.Aeneas.Std.Result.ok 3#i32
      else
        let __t_7 := id
        if __t_7 = 4#i32 then
          _root_.Aeneas.Std.Result.ok 4#i32
        else
          let __t_9 := id
          if __t_9 = 5#i32 then
            _root_.Aeneas.Std.Result.ok 5#i32
          else
            let __t_11 := id
            if __t_11 = 6#i32 then
              _root_.Aeneas.Std.Result.ok 6#i32
            else
              let __t_13 := id
              if __t_13 = 7#i32 then
                _root_.Aeneas.Std.Result.ok 7#i32
              else
                let __t_15 := id
                if __t_15 = 8#i32 then
                  _root_.Aeneas.Std.Result.ok 8#i32
                else
                  let __t_17 := id
                  if __t_17 = 9#i32 then
                    _root_.Aeneas.Std.Result.ok 9#i32
                  else
                    let __t_19 := id
                    if __t_19 = 12#i32 then
                      _root_.Aeneas.Std.Result.ok 10#i32
                    else
                      let __t_21 := id
                      if __t_21 = 10#i32 then
                        _root_.Aeneas.Std.Result.ok 11#i32
                      else
                        let __t_23 := id
                        if __t_23 = 11#i32 then
                          _root_.Aeneas.Std.Result.ok 12#i32
                        else
                          let __t_24 := (-1)#i32
                          _root_.Aeneas.Std.Result.ok __t_24

/-- `fn:wasm::leb128_i32_single_byte` -/
def leb128_i32_single_byte (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if (_root_.Pion.I32.band b 64#i32) ≠ 0#i32 then (_root_.Pion.I32.sub b 128#i32) else b)

/-- `fn:wasm::leb128_u32_5th_valid` -/
def leb128_u32_5th_valid (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (b >= 0#i32)) && (_root_.Decidable.decide (b < 16#i32)))

/-- `fn:wasm::leb128_i32_5th_valid` -/
def leb128_i32_5th_valid (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if (_root_.Pion.I32.band b 128#i32) ≠ 0#i32 then
    _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    let sign_bit := ((_root_.Pion.I32.band b 8#i32) != 0#i32)
    let high := (_root_.Pion.I32.band b 112#i32)
    _root_.Aeneas.Std.Result.ok (((!sign_bit) && (high == 0#i32)) || (sign_bit && (high == 112#i32)))

/-- `fn:wasm::val_type_code` -/
def val_type_code (vt : _root_.wasm.ValType) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  match vt with
  | .I32 =>
    _root_.Aeneas.Std.Result.ok 127#i32
  | .I64 =>
    _root_.Aeneas.Std.Result.ok 126#i32
  | .F32 =>
    _root_.Aeneas.Std.Result.ok 125#i32
  | .F64 =>
    _root_.Aeneas.Std.Result.ok 124#i32
  | .V128 =>
    _root_.Aeneas.Std.Result.ok 123#i32
  | .FuncRef =>
    _root_.Aeneas.Std.Result.ok 112#i32
  | .ExternRef =>
    _root_.Aeneas.Std.Result.ok 111#i32

/-- `fn:wasm::val_type_from_code` -/
def val_type_from_code (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.wasm.ValType) := do
  let __t_1 := b
  if __t_1 = 127#i32 then
    _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.wasm.ValType.I32 : (_root_.Option _root_.wasm.ValType))
  else
    let __t_3 := b
    if __t_3 = 126#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.wasm.ValType.I64 : (_root_.Option _root_.wasm.ValType))
    else
      let __t_5 := b
      if __t_5 = 125#i32 then
        _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.wasm.ValType.F32 : (_root_.Option _root_.wasm.ValType))
      else
        let __t_7 := b
        if __t_7 = 124#i32 then
          _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.wasm.ValType.F64 : (_root_.Option _root_.wasm.ValType))
        else
          let __t_9 := b
          if __t_9 = 123#i32 then
            _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.wasm.ValType.V128 : (_root_.Option _root_.wasm.ValType))
          else
            let __t_11 := b
            if __t_11 = 112#i32 then
              _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.wasm.ValType.FuncRef : (_root_.Option _root_.wasm.ValType))
            else
              let __t_13 := b
              if __t_13 = 111#i32 then
                _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.wasm.ValType.ExternRef : (_root_.Option _root_.wasm.ValType))
              else
                let __t_14 := (_root_.Option.none : (_root_.Option _root_.wasm.ValType))
                _root_.Aeneas.Std.Result.ok __t_14

/-- `fn:wasm::stack_type_compat` -/
def stack_type_compat (actual : _root_.Aeneas.Std.I32) (expect : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((actual == expect) || (actual == (-1)#i32)) || (expect == (-1)#i32))

/-- `fn:wasm::limits_err_code` -/
def limits_err_code (lim : _root_.wasm.Limits) (max_allowed : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if lim.shared then
    _root_.Aeneas.Std.Result.ok 1#i32
  else
    if lim.is_memory64 then
      _root_.Aeneas.Std.Result.ok 2#i32
    else
      if lim.min < 0#i64 then
        _root_.Aeneas.Std.Result.ok 3#i32
      else
        if lim.min > max_allowed then
          _root_.Aeneas.Std.Result.ok 4#i32
        else
          let __t := lim.max
          match __t with
          | .some mx =>
            if mx < lim.min then
              _root_.Aeneas.Std.Result.ok 5#i32
            else
              if mx > max_allowed then
                _root_.Aeneas.Std.Result.ok 6#i32
              else
                _root_.Aeneas.Std.Result.ok 0#i32
          | .none =>
            _root_.Aeneas.Std.Result.ok 0#i32

end wasm
