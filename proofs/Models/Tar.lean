/- Models of functions of the package `tar`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Tar
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace tar

/-- Pion enum `tar::TarError`. -/
inductive TarError where
  | InvalidHeader (a0 : _root_.String)
  | InvalidChecksum (a0 : _root_.Aeneas.Std.I64)
  | UnexpectedEof
  | FieldTooLong (a0 : _root_.String)
  | WriteTooLong
  | WriteAfterClose
  | IncompleteWrite (a0 : _root_.Aeneas.Std.I64)
  | InsecurePath (a0 : _root_.String)
  | LimitExceeded (a0 : _root_.String)
  | InvalidSparse (a0 : _root_.String)
  | IoError (a0 : _root_.String)

/-- `fn:tar::block_padding` -/
def block_padding (offset : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.band (_root_.Pion.I64.neg offset) 511#i64)

/-- `fn:tar::padded_size` -/
def padded_size (size : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I64 := do
  let __t ← _root_.tar.block_padding size
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.add size __t)

/-- `fn:tar::fits_in_octal` -/
def fits_in_octal (width : _root_.Aeneas.Std.I32) (x : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if ((_root_.Decidable.decide (x < 0#i64)) || (_root_.Decidable.decide (width <= 0#i32))) then
    _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    if width >= 22#i32 then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let oct_bits := (_root_.Pion.I32.mul (_root_.Pion.I32.sub width 1#i32) 3#i32)
      let __t ← _root_.Pion.I64.shl_i32 1#i64 oct_bits
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (x < __t))

/-- `fn:tar::fits_in_base256` -/
def fits_in_base256 (width : _root_.Aeneas.Std.I32) (x : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if width <= 0#i32 then
    _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    if width >= 9#i32 then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let bin_bits := (_root_.Pion.I32.mul (_root_.Pion.I32.sub width 1#i32) 8#i32)
      let limit ← _root_.Pion.I64.shl_i32 1#i64 bin_bits
      _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (x >= (_root_.Pion.I64.neg limit))) && (_root_.Decidable.decide (x < limit)))

def parse_octal_slice_loop0.body (e : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) (s : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 _root_.Aeneas.Std.I32) := do
  if s < e then
    let __t ← _root_.Pion.Bytes.get data s
    let b := (_root_.Pion.U8.to_int __t)
    if ((b == 32#i32) || (b == 0#i32)) then
      let s1 := (_root_.Pion.I32.add s 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont s1)
    else
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done s)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done s)

def parse_octal_slice_loop0 (e : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) (s : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 :=
  _root_.Aeneas.Std.loop (fun s => _root_.tar.parse_octal_slice_loop0.body e data s) s

def parse_octal_slice_loop1.body (s : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) (e : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 _root_.Aeneas.Std.I32) := do
  if e > s then
    let __t_1 ← _root_.Pion.Bytes.get data (_root_.Pion.I32.sub e 1#i32)
    let b_1 := (_root_.Pion.U8.to_int __t_1)
    if ((b_1 == 32#i32) || (b_1 == 0#i32)) then
      let e1 := (_root_.Pion.I32.sub e 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont e1)
    else
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done e)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done e)

def parse_octal_slice_loop1 (s : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) (e : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 :=
  _root_.Aeneas.Std.loop (fun e => _root_.tar.parse_octal_slice_loop1.body s data e) e

def parse_octal_slice_loop2.body (data : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (e : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) := do
  if i < e then
    let __t_2 ← _root_.Pion.Bytes.get data i
    if (_root_.Pion.U8.to_int __t_2) = 0#i32 then
      let e1 := i
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, e1))
    else
      let i1 := (_root_.Pion.I32.add i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, e))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, e))

def parse_octal_slice_loop2 (data : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (e : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun (i, e) => _root_.tar.parse_octal_slice_loop2.body data i e) (i, e)

def parse_octal_slice_loop3.body (e : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I64) (_root_.Sum (_root_.Pion.Res _root_.Aeneas.Std.I64 _root_.tar.TarError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I64))) := do
  if i < e then
    let __t_3 ← _root_.Pion.Bytes.get data i
    let d := (_root_.Pion.I32.sub (_root_.Pion.U8.to_int __t_3) 48#i32)
    if ((_root_.Decidable.decide (d < 0#i32)) || (_root_.Decidable.decide (d > 7#i32))) then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err (_root_.tar.TarError.InvalidHeader ("invalid octal digit")) : (_root_.Pion.Res _root_.Aeneas.Std.I64 _root_.tar.TarError))))
    else
      let __t_4 ← _root_.Pion.I64.shl_i32 acc 3#i32
      let acc1 := (_root_.Pion.I64.bor __t_4 (_root_.Pion.I32.to_int64 d))
      let i1 := (_root_.Pion.I32.add i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, acc1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (i, acc)))

def parse_octal_slice_loop3 (e : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Pion.Res _root_.Aeneas.Std.I64 _root_.tar.TarError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I64)) :=
  _root_.Aeneas.Std.loop (fun (i, acc) => _root_.tar.parse_octal_slice_loop3.body e data i acc) (i, acc)

def parse_octal_slice_loop4.body (e : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) (max_before_shift : _root_.Aeneas.Std.U64) (i : _root_.Aeneas.Std.I32) (acc_1 : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64) (_root_.Sum (_root_.Pion.Res _root_.Aeneas.Std.I64 _root_.tar.TarError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64))) := do
  if i < e then
    let __t_5 ← _root_.Pion.Bytes.get data i
    let b_2 := (_root_.Pion.U8.to_int __t_5)
    if ((_root_.Decidable.decide (b_2 < 48#i32)) || (_root_.Decidable.decide (b_2 > 55#i32))) then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err (_root_.tar.TarError.InvalidHeader ("invalid octal digit")) : (_root_.Pion.Res _root_.Aeneas.Std.I64 _root_.tar.TarError))))
    else
      if acc_1 > max_before_shift then
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err (_root_.tar.TarError.InvalidHeader ("octal integer overflow")) : (_root_.Pion.Res _root_.Aeneas.Std.I64 _root_.tar.TarError))))
      else
        let __t_6 ← _root_.Pion.U64.shl acc_1 3#u64
        let acc_11 := (_root_.Pion.U64.bor __t_6 (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.I32.sub b_2 48#i32))))
        let i1 := (_root_.Pion.I32.add i 1#i32)
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, acc_11))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (i, acc_1)))

def parse_octal_slice_loop4 (e : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) (max_before_shift : _root_.Aeneas.Std.U64) (i : _root_.Aeneas.Std.I32) (acc_1 : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Pion.Res _root_.Aeneas.Std.I64 _root_.tar.TarError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64)) :=
  _root_.Aeneas.Std.loop (fun (i, acc_1) => _root_.tar.parse_octal_slice_loop4.body e data max_before_shift i acc_1) (i, acc_1)

/-- `fn:tar::parse_octal_slice` -/
def parse_octal_slice (data : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Aeneas.Std.I64 _root_.tar.TarError) := do
  let s := start
  let e := «end»
  let s1 ← _root_.tar.parse_octal_slice_loop0 e data s
  let e1 ← _root_.tar.parse_octal_slice_loop1 s1 data e
  if s1 >= e1 then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok 0#i64 : (_root_.Pion.Res _root_.Aeneas.Std.I64 _root_.tar.TarError))
  else
    let i := s1
    let (i1, e2) ← _root_.tar.parse_octal_slice_loop2 data i e1
    if s1 >= e2 then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok 0#i64 : (_root_.Pion.Res _root_.Aeneas.Std.I64 _root_.tar.TarError))
    else
      if (_root_.Pion.I32.sub e2 s1) <= 20#i32 then
        let acc := 0#i64
        let i2 := s1
        let __s ← _root_.tar.parse_octal_slice_loop3 e2 data i2 acc
        match __s with
        | .inl __r => _root_.Aeneas.Std.Result.ok __r
        | .inr (i3, acc1) =>
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok acc1 : (_root_.Pion.Res _root_.Aeneas.Std.I64 _root_.tar.TarError))
      else
        let acc_1 := 0#u64
        let max_before_shift := 2305843009213693951#u64
        let i4 := s1
        let __s1 ← _root_.tar.parse_octal_slice_loop4 e2 data max_before_shift i4 acc_1
        match __s1 with
        | .inl __r1 => _root_.Aeneas.Std.Result.ok __r1
        | .inr (i5, acc_11) =>
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.Pion.U64.to_int64 acc_11) : (_root_.Pion.Res _root_.Aeneas.Std.I64 _root_.tar.TarError))

def parse_numeric_slice_loop0.body («end» : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) (inv : _root_.Aeneas.Std.I32) (start : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (x : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64) (_root_.Sum (_root_.Pion.Res _root_.Aeneas.Std.I64 _root_.tar.TarError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64))) := do
  if i < «end» then
    let __t_3 ← _root_.Pion.Bytes.get data i
    let c := (_root_.Pion.I32.bxor (_root_.Pion.U8.to_int __t_3) inv)
    let c1 ← do
      if i = start then
        let c2 := (_root_.Pion.I32.band c 127#i32)
        _root_.Aeneas.Std.Result.ok c2
      else
        _root_.Aeneas.Std.Result.ok c
    let __t_4 ← _root_.Pion.U64.shr x 56#u64
    if __t_4 > 0#u64 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl (_root_.Pion.Res.Err (_root_.tar.TarError.InvalidHeader ("base-256 integer overflow")) : (_root_.Pion.Res _root_.Aeneas.Std.I64 _root_.tar.TarError))))
    else
      let __t_5 ← _root_.Pion.U64.shl x 8#u64
      let x1 := (_root_.Pion.U64.bor __t_5 (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 c1)))
      let i1 := (_root_.Pion.I32.add i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, x1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (i, x)))

def parse_numeric_slice_loop0 («end» : _root_.Aeneas.Std.I32) (data : _root_.Pion.Bytes) (inv : _root_.Aeneas.Std.I32) (start : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (x : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Pion.Res _root_.Aeneas.Std.I64 _root_.tar.TarError) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64)) :=
  _root_.Aeneas.Std.loop (fun (i, x) => _root_.tar.parse_numeric_slice_loop0.body «end» data inv start i x) (i, x)

/-- `fn:tar::parse_numeric_slice` -/
def parse_numeric_slice (data : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Aeneas.Std.I64 _root_.tar.TarError) := do
  let __t_1 ← do
    if start < «end» then
      let __t ← _root_.Pion.Bytes.get data start
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.I32.band (_root_.Pion.U8.to_int __t) 128#i32) != 0#i32)
    else
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  if __t_1 then
    let __t_2 ← _root_.Pion.Bytes.get data start
    let inv := (if (_root_.Pion.I32.band (_root_.Pion.U8.to_int __t_2) 64#i32) ≠ 0#i32 then 255#i32 else 0#i32)
    let x := 0#u64
    let i := start
    let __s ← _root_.tar.parse_numeric_slice_loop0 «end» data inv start i x
    match __s with
    | .inl __r => _root_.Aeneas.Std.Result.ok __r
    | .inr (i1, x1) =>
      let __t_6 ← _root_.Pion.U64.shr x1 63#u64
      if __t_6 > 0#u64 then
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err (_root_.tar.TarError.InvalidHeader ("base-256 integer overflow")) : (_root_.Pion.Res _root_.Aeneas.Std.I64 _root_.tar.TarError))
      else
        if inv = 255#i32 then
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.Pion.I64.sub (_root_.Pion.I64.neg (_root_.Pion.U64.to_int64 x1)) 1#i64) : (_root_.Pion.Res _root_.Aeneas.Std.I64 _root_.tar.TarError))
        else
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.Pion.U64.to_int64 x1) : (_root_.Pion.Res _root_.Aeneas.Std.I64 _root_.tar.TarError))
  else
    let __t_7 ← _root_.tar.parse_octal_slice data start «end»
    _root_.Aeneas.Std.Result.ok __t_7

def format_octal_into_loop0.body (width : _root_.Aeneas.Std.I32) (off : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (buf : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < (_root_.Pion.I32.sub width 1#i32) then
    let __t_1 := (_root_.Pion.I32.add off i)
    let buf1 ← _root_.Pion.Bytes.set buf __t_1 (_root_.Pion.I32.to_byte 48#i32)
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, buf1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, buf))

def format_octal_into_loop0 (width : _root_.Aeneas.Std.I32) (off : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (buf : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, buf) => _root_.tar.format_octal_into_loop0.body width off i buf) (i, buf)

def format_octal_into_loop1.body (off : _root_.Aeneas.Std.I32) (pos : _root_.Aeneas.Std.I32) (buf : _root_.Pion.Bytes) (v : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I64) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I64)) := do
  if pos >= off then
    let __t_5 := pos
    let buf1 ← _root_.Pion.Bytes.set buf __t_5 (_root_.Pion.I32.to_byte (_root_.Pion.I32.add 48#i32 (_root_.Pion.I64.to_int (_root_.Pion.I64.band v 7#i64))))
    let v1 ← _root_.Pion.I64.shr_i32 v 3#i32
    let pos1 := (_root_.Pion.I32.sub pos 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (pos1, buf1, v1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (pos, buf, v))

def format_octal_into_loop1 (off : _root_.Aeneas.Std.I32) (pos : _root_.Aeneas.Std.I32) (buf : _root_.Pion.Bytes) (v : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I64) :=
  _root_.Aeneas.Std.loop (fun (pos, buf, v) => _root_.tar.format_octal_into_loop1.body off pos buf v) (pos, buf, v)

/-- `fn:tar::format_octal_into` -/
def format_octal_into (buf : _root_.Pion.Bytes) (off : _root_.Aeneas.Std.I32) (width : _root_.Aeneas.Std.I32) (x : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Bool × _root_.Pion.Bytes) := do
  let __t ← _root_.tar.fits_in_octal width x
  if (!__t) then
    let i := 0#i32
    let (i1, buf1) ← _root_.tar.format_octal_into_loop0 width off i buf
    let buf2 ← do
      if width > 0#i32 then
        let __t_3 := (_root_.Pion.I32.sub (_root_.Pion.I32.add off width) 1#i32)
        let buf3 ← _root_.Pion.Bytes.set buf1 __t_3 (_root_.Pion.I32.to_byte 0#i32)
        _root_.Aeneas.Std.Result.ok buf3
      else
        _root_.Aeneas.Std.Result.ok buf1
    _root_.Aeneas.Std.Result.ok (_root_.Bool.false, buf2)
  else
    let v := x
    let pos := (_root_.Pion.I32.sub (_root_.Pion.I32.add off width) 2#i32)
    let (pos1, buf4, v1) ← _root_.tar.format_octal_into_loop1 off pos buf v
    let __t_8 := (_root_.Pion.I32.sub (_root_.Pion.I32.add off width) 1#i32)
    let buf5 ← _root_.Pion.Bytes.set buf4 __t_8 (_root_.Pion.I32.to_byte 0#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Bool.true, buf5)

def format_numeric_into_loop0.body (off : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (buf : _root_.Pion.Bytes) (v : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I64) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I64)) := do
  if i >= 0#i32 then
    let __t_4 := (_root_.Pion.I32.add off i)
    let buf1 ← _root_.Pion.Bytes.set buf __t_4 (_root_.Pion.I32.to_byte (_root_.Pion.I64.to_int (_root_.Pion.I64.band v 255#i64)))
    let v1 ← _root_.Pion.I64.shr_i32 v 8#i32
    let i1 := (_root_.Pion.I32.sub i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, buf1, v1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, buf, v))

def format_numeric_into_loop0 (off : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (buf : _root_.Pion.Bytes) (v : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I64) :=
  _root_.Aeneas.Std.loop (fun (i, buf, v) => _root_.tar.format_numeric_into_loop0.body off i buf v) (i, buf, v)

/-- `fn:tar::format_numeric_into` -/
def format_numeric_into (buf : _root_.Pion.Bytes) (off : _root_.Aeneas.Std.I32) (width : _root_.Aeneas.Std.I32) (x : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Bool × _root_.Pion.Bytes) := do
  let __t ← _root_.tar.fits_in_octal width x
  if __t then
    let (__t_2, buf1) ← _root_.tar.format_octal_into buf off width x
    _root_.Aeneas.Std.Result.ok (__t_2, buf1)
  else
    let __t_3 ← _root_.tar.fits_in_base256 width x
    if __t_3 then
      let v := x
      let i := (_root_.Pion.I32.sub width 1#i32)
      let (i1, buf2, v1) ← _root_.tar.format_numeric_into_loop0 off i buf v
      let __t_7 := off
      let __t_8 ← _root_.Pion.Bytes.get buf2 off
      let buf3 ← _root_.Pion.Bytes.set buf2 __t_7 (_root_.Pion.I32.to_byte (_root_.Pion.I32.bor (_root_.Pion.U8.to_int __t_8) 128#i32))
      _root_.Aeneas.Std.Result.ok (_root_.Bool.true, buf3)
    else
      let (__u, buf4) ← _root_.tar.format_octal_into buf off width 0#i64
      _root_.Aeneas.Std.Result.ok (_root_.Bool.false, buf4)

/-- `fn:tar::format_numeric` -/
def format_numeric (width : _root_.Aeneas.Std.I32) (x : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Pion.Bytes _root_.tar.TarError) := do
  if width <= 0#i32 then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err (_root_.tar.TarError.FieldTooLong ("width must be > 0")) : (_root_.Pion.Res _root_.Pion.Bytes _root_.tar.TarError))
  else
    let out := (_root_.Pion.Bytes.new width)
    let (__t_1, out1) ← _root_.tar.format_numeric_into out 0#i32 width x
    if (!__t_1) then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err (_root_.tar.TarError.FieldTooLong ("integer does not fit in field")) : (_root_.Pion.Res _root_.Pion.Bytes _root_.tar.TarError))
    else
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok out1 : (_root_.Pion.Res _root_.Pion.Bytes _root_.tar.TarError))

/-- `fn:tar::ascii_upper` -/
def ascii_upper (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (c >= 97#i32)) && (_root_.Decidable.decide (c <= 122#i32))) then (_root_.Pion.I32.sub c 32#i32) else c)

/-- `fn:tar::is_path_sep` -/
def is_path_sep (c : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((c == 47#i32) || (c == 92#i32))

/-- `fn:tar::is_dotdot_segment` -/
def is_dotdot_segment (b : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t_1 ← do
    if (_root_.Pion.I32.sub «end» start) = 2#i32 then
      let __t ← _root_.Pion.Bytes.get b start
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.U8.to_int __t) == 46#i32)
    else
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  if __t_1 then
    let __t_2 ← _root_.Pion.Bytes.get b (_root_.Pion.I32.add start 1#i32)
    _root_.Aeneas.Std.Result.ok ((_root_.Pion.U8.to_int __t_2) == 46#i32)
  else
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

def has_invalid_path_byte_loop0.body (n : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32)) := do
  if i < n then
    let __t_1 ← _root_.Pion.Bytes.get b i
    let c := (_root_.Pion.U8.to_int __t_1)
    if ((c == 0#i32) || (c == 58#i32)) then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl _root_.Bool.true))
    else
      let i1 := (_root_.Pion.I32.add i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont i1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr i))

def has_invalid_path_byte_loop0 (n : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun i => _root_.tar.has_invalid_path_byte_loop0.body n b i) i

/-- `fn:tar::has_invalid_path_byte` -/
def has_invalid_path_byte (b : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let n ← _root_.Pion.Bytes.length b
  let i := 0#i32
  let __s ← _root_.tar.has_invalid_path_byte_loop0 n b i
  match __s with
  | .inl __r => _root_.Aeneas.Std.Result.ok __r
  | .inr i1 =>
    _root_.Aeneas.Std.Result.ok _root_.Bool.false

def is_windows_reserved_name_loop0.body («end» : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) (base_end : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 _root_.Aeneas.Std.I32) := do
  let __t_1 ← do
    if base_end < «end» then
      let __t ← _root_.Pion.Bytes.get b base_end
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.U8.to_int __t) != 46#i32)
    else
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  if __t_1 then
    let base_end1 := (_root_.Pion.I32.add base_end 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont base_end1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done base_end)

def is_windows_reserved_name_loop0 («end» : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) (base_end : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 :=
  _root_.Aeneas.Std.loop (fun base_end => _root_.tar.is_windows_reserved_name_loop0.body «end» b base_end) base_end

def is_windows_reserved_name_loop1.body (start : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) (base_end : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow _root_.Aeneas.Std.I32 _root_.Aeneas.Std.I32) := do
  let __t_3 ← do
    if base_end > start then
      let __t_2 ← _root_.Pion.Bytes.get b (_root_.Pion.I32.sub base_end 1#i32)
      _root_.Aeneas.Std.Result.ok ((_root_.Pion.U8.to_int __t_2) == 32#i32)
    else
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  if __t_3 then
    let base_end1 := (_root_.Pion.I32.sub base_end 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont base_end1)
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done base_end)

def is_windows_reserved_name_loop1 (start : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) (base_end : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 :=
  _root_.Aeneas.Std.loop (fun base_end => _root_.tar.is_windows_reserved_name_loop1.body start b base_end) base_end

/-- `fn:tar::is_windows_reserved_name` -/
def is_windows_reserved_name (b : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) («end» : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let base_end := start
  let base_end1 ← _root_.tar.is_windows_reserved_name_loop0 «end» b base_end
  let base_end2 ← _root_.tar.is_windows_reserved_name_loop1 start b base_end1
  let blen := (_root_.Pion.I32.sub base_end2 start)
  if blen = 3#i32 then
    let __t_4 ← _root_.Pion.Bytes.get b start
    let c0 ← _root_.tar.ascii_upper (_root_.Pion.U8.to_int __t_4)
    let __t_6 ← _root_.Pion.Bytes.get b (_root_.Pion.I32.add start 1#i32)
    let c1 ← _root_.tar.ascii_upper (_root_.Pion.U8.to_int __t_6)
    let __t_8 ← _root_.Pion.Bytes.get b (_root_.Pion.I32.add start 2#i32)
    let c2 ← _root_.tar.ascii_upper (_root_.Pion.U8.to_int __t_8)
    if ((((((c0 == 67#i32) && (c1 == 79#i32)) && (c2 == 78#i32)) || (((c0 == 80#i32) && (c1 == 82#i32)) && (c2 == 78#i32))) || (((c0 == 65#i32) && (c1 == 85#i32)) && (c2 == 88#i32))) || (((c0 == 78#i32) && (c1 == 85#i32)) && (c2 == 76#i32))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    if blen = 4#i32 then
      let __t_10 ← _root_.Pion.Bytes.get b start
      let c0_1 ← _root_.tar.ascii_upper (_root_.Pion.U8.to_int __t_10)
      let __t_12 ← _root_.Pion.Bytes.get b (_root_.Pion.I32.add start 1#i32)
      let c1_1 ← _root_.tar.ascii_upper (_root_.Pion.U8.to_int __t_12)
      let __t_14 ← _root_.Pion.Bytes.get b (_root_.Pion.I32.add start 2#i32)
      let c2_1 ← _root_.tar.ascii_upper (_root_.Pion.U8.to_int __t_14)
      let __t_16 ← _root_.Pion.Bytes.get b (_root_.Pion.I32.add start 3#i32)
      let c3 := (_root_.Pion.U8.to_int __t_16)
      if ((_root_.Decidable.decide (c3 >= 49#i32)) && (_root_.Decidable.decide (c3 <= 57#i32))) then
        if ((((c0_1 == 67#i32) && (c1_1 == 79#i32)) && (c2_1 == 77#i32)) || (((c0_1 == 76#i32) && (c1_1 == 80#i32)) && (c2_1 == 84#i32))) then
          _root_.Aeneas.Std.Result.ok _root_.Bool.true
        else
          _root_.Aeneas.Std.Result.ok _root_.Bool.false
      else
        _root_.Aeneas.Std.Result.ok _root_.Bool.false
    else
      _root_.Aeneas.Std.Result.ok _root_.Bool.false

def validate_extract_path_bytes_loop0.body (n : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (start : _root_.Aeneas.Std.I32) (kept : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) (_root_.Sum _root_.Bool (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32))) := do
  if i <= n then
    let is_sep ← do
      if i = n then
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
      else
        let __t_4 ← _root_.Pion.Bytes.get b i
        let __t_5 ← _root_.tar.is_path_sep (_root_.Pion.U8.to_int __t_4)
        _root_.Aeneas.Std.Result.ok __t_5
    let __s : (_root_.Sum _root_.Bool (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) ← do
      if is_sep then
        let __t_7 ← _root_.tar.is_dotdot_segment b start i
        if __t_7 then
          _root_.Aeneas.Std.Result.ok (.inl _root_.Bool.false)
        else
          let seg_len := (_root_.Pion.I32.sub i start)
          let __t_10 ← do
            if seg_len > 0#i32 then
              if seg_len = 1#i32 then
                let __t_8 ← _root_.Pion.Bytes.get b start
                let __t_9 := ((_root_.Pion.U8.to_int __t_8) == 46#i32)
                _root_.Aeneas.Std.Result.ok (!__t_9)
              else
                let __t_91 := _root_.Bool.false
                _root_.Aeneas.Std.Result.ok (!__t_91)
            else
              _root_.Aeneas.Std.Result.ok _root_.Bool.false
          let __s1 : (_root_.Sum _root_.Bool _root_.Aeneas.Std.I32) ← do
            if __t_10 then
              let __t_11 ← _root_.tar.is_windows_reserved_name b start i
              if __t_11 then
                _root_.Aeneas.Std.Result.ok (.inl _root_.Bool.false)
              else
                let kept1 := (_root_.Pion.I32.add kept 1#i32)
                _root_.Aeneas.Std.Result.ok (.inr kept1)
            else
              _root_.Aeneas.Std.Result.ok (.inr kept)
          match __s1 with
          | .inl __r => _root_.Aeneas.Std.Result.ok (.inl __r)
          | .inr kept2 =>
            let start1 := (_root_.Pion.I32.add i 1#i32)
            _root_.Aeneas.Std.Result.ok (.inr (kept2, start1))
      else
        _root_.Aeneas.Std.Result.ok (.inr (kept, start))
    match __s with
    | .inl __r1 => _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl __r1))
    | .inr (kept3, start2) =>
      let i1 := (_root_.Pion.I32.add i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, start2, kept3))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (i, start, kept)))

def validate_extract_path_bytes_loop0 (n : _root_.Aeneas.Std.I32) (b : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (start : _root_.Aeneas.Std.I32) (kept : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum _root_.Bool (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (i, start, kept) => _root_.tar.validate_extract_path_bytes_loop0.body n b i start kept) (i, start, kept)

/-- `fn:tar::validate_extract_path_bytes` -/
def validate_extract_path_bytes (b : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let n ← _root_.Pion.Bytes.length b
  if n = 0#i32 then
    _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    let __t_1 ← _root_.Pion.Bytes.get b 0#i32
    let __t_2 ← _root_.tar.is_path_sep (_root_.Pion.U8.to_int __t_1)
    if __t_2 then
      _root_.Aeneas.Std.Result.ok _root_.Bool.false
    else
      let __t_3 ← _root_.tar.has_invalid_path_byte b
      if __t_3 then
        _root_.Aeneas.Std.Result.ok _root_.Bool.false
      else
        let kept := 0#i32
        let start := 0#i32
        let i := 0#i32
        let __s ← _root_.tar.validate_extract_path_bytes_loop0 n b i start kept
        match __s with
        | .inl __r => _root_.Aeneas.Std.Result.ok __r
        | .inr (i1, start1, kept1) =>
          _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (kept1 > 0#i32))

/-- `fn:tar::type_reg` -/
def type_reg :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U8 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.to_byte 48#i32)

/-- `fn:tar::type_reg_a` -/
def type_reg_a :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U8 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.to_byte 0#i32)

/-- `fn:tar::type_link` -/
def type_link :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U8 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.to_byte 49#i32)

/-- `fn:tar::type_symlink` -/
def type_symlink :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U8 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.to_byte 50#i32)

/-- `fn:tar::type_char` -/
def type_char :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U8 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.to_byte 51#i32)

/-- `fn:tar::type_block` -/
def type_block :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U8 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.to_byte 52#i32)

/-- `fn:tar::type_dir` -/
def type_dir :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U8 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.to_byte 53#i32)

/-- `fn:tar::type_fifo` -/
def type_fifo :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U8 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.to_byte 54#i32)

/-- `fn:tar::type_cont` -/
def type_cont :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U8 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.to_byte 55#i32)

/-- `fn:tar::type_x_header` -/
def type_x_header :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U8 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.to_byte 120#i32)

/-- `fn:tar::type_x_global_header` -/
def type_x_global_header :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U8 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.to_byte 103#i32)

/-- `fn:tar::type_gnu_sparse` -/
def type_gnu_sparse :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U8 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.to_byte 83#i32)

/-- `fn:tar::type_gnu_long_name` -/
def type_gnu_long_name :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U8 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.to_byte 76#i32)

/-- `fn:tar::type_gnu_long_link` -/
def type_gnu_long_link :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U8 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.to_byte 75#i32)

end tar
