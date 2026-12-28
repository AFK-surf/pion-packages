/- Models of functions of the package `sha3`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Sha3
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace sha3

def keccak_f1600_loop0.body (rc : (_root_.Pion.ImmArray _root_.Aeneas.Std.U64)) (r : _root_.Aeneas.Std.I32) (a00 : _root_.Aeneas.Std.U64) (a05 : _root_.Aeneas.Std.U64) (a10 : _root_.Aeneas.Std.U64) (a15 : _root_.Aeneas.Std.U64) (a20 : _root_.Aeneas.Std.U64) (a01 : _root_.Aeneas.Std.U64) (a06 : _root_.Aeneas.Std.U64) (a11 : _root_.Aeneas.Std.U64) (a16 : _root_.Aeneas.Std.U64) (a21 : _root_.Aeneas.Std.U64) (a02 : _root_.Aeneas.Std.U64) (a07 : _root_.Aeneas.Std.U64) (a12 : _root_.Aeneas.Std.U64) (a17 : _root_.Aeneas.Std.U64) (a22 : _root_.Aeneas.Std.U64) (a03 : _root_.Aeneas.Std.U64) (a08 : _root_.Aeneas.Std.U64) (a13 : _root_.Aeneas.Std.U64) (a18 : _root_.Aeneas.Std.U64) (a23 : _root_.Aeneas.Std.U64) (a04 : _root_.Aeneas.Std.U64) (a09 : _root_.Aeneas.Std.U64) (a14 : _root_.Aeneas.Std.U64) (a19 : _root_.Aeneas.Std.U64) (a24 : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64)) := do
  if r < 24#i32 then
    let c0 := (_root_.Pion.U64.bxor (_root_.Pion.U64.bxor (_root_.Pion.U64.bxor (_root_.Pion.U64.bxor a00 a05) a10) a15) a20)
    let c1 := (_root_.Pion.U64.bxor (_root_.Pion.U64.bxor (_root_.Pion.U64.bxor (_root_.Pion.U64.bxor a01 a06) a11) a16) a21)
    let c2 := (_root_.Pion.U64.bxor (_root_.Pion.U64.bxor (_root_.Pion.U64.bxor (_root_.Pion.U64.bxor a02 a07) a12) a17) a22)
    let c3 := (_root_.Pion.U64.bxor (_root_.Pion.U64.bxor (_root_.Pion.U64.bxor (_root_.Pion.U64.bxor a03 a08) a13) a18) a23)
    let c4 := (_root_.Pion.U64.bxor (_root_.Pion.U64.bxor (_root_.Pion.U64.bxor (_root_.Pion.U64.bxor a04 a09) a14) a19) a24)
    let d0 := (_root_.Pion.U64.bxor c4 (_root_.Pion.U64.rotate_left c1 1#i32))
    let d1 := (_root_.Pion.U64.bxor c0 (_root_.Pion.U64.rotate_left c2 1#i32))
    let d2 := (_root_.Pion.U64.bxor c1 (_root_.Pion.U64.rotate_left c3 1#i32))
    let d3 := (_root_.Pion.U64.bxor c2 (_root_.Pion.U64.rotate_left c4 1#i32))
    let d4 := (_root_.Pion.U64.bxor c3 (_root_.Pion.U64.rotate_left c0 1#i32))
    let b00 := (_root_.Pion.U64.bxor a00 d0)
    let b16 := (_root_.Pion.U64.rotate_left (_root_.Pion.U64.bxor a05 d0) 36#i32)
    let b07 := (_root_.Pion.U64.rotate_left (_root_.Pion.U64.bxor a10 d0) 3#i32)
    let b23 := (_root_.Pion.U64.rotate_left (_root_.Pion.U64.bxor a15 d0) 41#i32)
    let b14 := (_root_.Pion.U64.rotate_left (_root_.Pion.U64.bxor a20 d0) 18#i32)
    let b10 := (_root_.Pion.U64.rotate_left (_root_.Pion.U64.bxor a01 d1) 1#i32)
    let b01 := (_root_.Pion.U64.rotate_left (_root_.Pion.U64.bxor a06 d1) 44#i32)
    let b17 := (_root_.Pion.U64.rotate_left (_root_.Pion.U64.bxor a11 d1) 10#i32)
    let b08 := (_root_.Pion.U64.rotate_left (_root_.Pion.U64.bxor a16 d1) 45#i32)
    let b24 := (_root_.Pion.U64.rotate_left (_root_.Pion.U64.bxor a21 d1) 2#i32)
    let b20 := (_root_.Pion.U64.rotate_left (_root_.Pion.U64.bxor a02 d2) 62#i32)
    let b11 := (_root_.Pion.U64.rotate_left (_root_.Pion.U64.bxor a07 d2) 6#i32)
    let b02 := (_root_.Pion.U64.rotate_left (_root_.Pion.U64.bxor a12 d2) 43#i32)
    let b18 := (_root_.Pion.U64.rotate_left (_root_.Pion.U64.bxor a17 d2) 15#i32)
    let b09 := (_root_.Pion.U64.rotate_left (_root_.Pion.U64.bxor a22 d2) 61#i32)
    let b05 := (_root_.Pion.U64.rotate_left (_root_.Pion.U64.bxor a03 d3) 28#i32)
    let b21 := (_root_.Pion.U64.rotate_left (_root_.Pion.U64.bxor a08 d3) 55#i32)
    let b12 := (_root_.Pion.U64.rotate_left (_root_.Pion.U64.bxor a13 d3) 25#i32)
    let b03 := (_root_.Pion.U64.rotate_left (_root_.Pion.U64.bxor a18 d3) 21#i32)
    let b19 := (_root_.Pion.U64.rotate_left (_root_.Pion.U64.bxor a23 d3) 56#i32)
    let b15 := (_root_.Pion.U64.rotate_left (_root_.Pion.U64.bxor a04 d4) 27#i32)
    let b06 := (_root_.Pion.U64.rotate_left (_root_.Pion.U64.bxor a09 d4) 20#i32)
    let b22 := (_root_.Pion.U64.rotate_left (_root_.Pion.U64.bxor a14 d4) 39#i32)
    let b13 := (_root_.Pion.U64.rotate_left (_root_.Pion.U64.bxor a19 d4) 8#i32)
    let b04 := (_root_.Pion.U64.rotate_left (_root_.Pion.U64.bxor a24 d4) 14#i32)
    let __t_25 ← _root_.Pion.ImmArray.get rc r
    let a001 := (_root_.Pion.U64.bxor (_root_.Pion.U64.bxor b00 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b01 18446744073709551615#u64) b02)) __t_25)
    let a011 := (_root_.Pion.U64.bxor b01 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b02 18446744073709551615#u64) b03))
    let a021 := (_root_.Pion.U64.bxor b02 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b03 18446744073709551615#u64) b04))
    let a031 := (_root_.Pion.U64.bxor b03 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b04 18446744073709551615#u64) b00))
    let a041 := (_root_.Pion.U64.bxor b04 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b00 18446744073709551615#u64) b01))
    let a051 := (_root_.Pion.U64.bxor b05 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b06 18446744073709551615#u64) b07))
    let a061 := (_root_.Pion.U64.bxor b06 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b07 18446744073709551615#u64) b08))
    let a071 := (_root_.Pion.U64.bxor b07 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b08 18446744073709551615#u64) b09))
    let a081 := (_root_.Pion.U64.bxor b08 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b09 18446744073709551615#u64) b05))
    let a091 := (_root_.Pion.U64.bxor b09 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b05 18446744073709551615#u64) b06))
    let a101 := (_root_.Pion.U64.bxor b10 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b11 18446744073709551615#u64) b12))
    let a111 := (_root_.Pion.U64.bxor b11 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b12 18446744073709551615#u64) b13))
    let a121 := (_root_.Pion.U64.bxor b12 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b13 18446744073709551615#u64) b14))
    let a131 := (_root_.Pion.U64.bxor b13 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b14 18446744073709551615#u64) b10))
    let a141 := (_root_.Pion.U64.bxor b14 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b10 18446744073709551615#u64) b11))
    let a151 := (_root_.Pion.U64.bxor b15 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b16 18446744073709551615#u64) b17))
    let a161 := (_root_.Pion.U64.bxor b16 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b17 18446744073709551615#u64) b18))
    let a171 := (_root_.Pion.U64.bxor b17 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b18 18446744073709551615#u64) b19))
    let a181 := (_root_.Pion.U64.bxor b18 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b19 18446744073709551615#u64) b15))
    let a191 := (_root_.Pion.U64.bxor b19 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b15 18446744073709551615#u64) b16))
    let a201 := (_root_.Pion.U64.bxor b20 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b21 18446744073709551615#u64) b22))
    let a211 := (_root_.Pion.U64.bxor b21 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b22 18446744073709551615#u64) b23))
    let a221 := (_root_.Pion.U64.bxor b22 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b23 18446744073709551615#u64) b24))
    let a231 := (_root_.Pion.U64.bxor b23 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b24 18446744073709551615#u64) b20))
    let a241 := (_root_.Pion.U64.bxor b24 (_root_.Pion.U64.band (_root_.Pion.U64.bxor b20 18446744073709551615#u64) b21))
    let r1 := (_root_.Pion.I32.add r 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (r1, a001, a051, a101, a151, a201, a011, a061, a111, a161, a211, a021, a071, a121, a171, a221, a031, a081, a131, a181, a231, a041, a091, a141, a191, a241))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (r, a00, a05, a10, a15, a20, a01, a06, a11, a16, a21, a02, a07, a12, a17, a22, a03, a08, a13, a18, a23, a04, a09, a14, a19, a24))

def keccak_f1600_loop0 (rc : (_root_.Pion.ImmArray _root_.Aeneas.Std.U64)) (r : _root_.Aeneas.Std.I32) (a00 : _root_.Aeneas.Std.U64) (a05 : _root_.Aeneas.Std.U64) (a10 : _root_.Aeneas.Std.U64) (a15 : _root_.Aeneas.Std.U64) (a20 : _root_.Aeneas.Std.U64) (a01 : _root_.Aeneas.Std.U64) (a06 : _root_.Aeneas.Std.U64) (a11 : _root_.Aeneas.Std.U64) (a16 : _root_.Aeneas.Std.U64) (a21 : _root_.Aeneas.Std.U64) (a02 : _root_.Aeneas.Std.U64) (a07 : _root_.Aeneas.Std.U64) (a12 : _root_.Aeneas.Std.U64) (a17 : _root_.Aeneas.Std.U64) (a22 : _root_.Aeneas.Std.U64) (a03 : _root_.Aeneas.Std.U64) (a08 : _root_.Aeneas.Std.U64) (a13 : _root_.Aeneas.Std.U64) (a18 : _root_.Aeneas.Std.U64) (a23 : _root_.Aeneas.Std.U64) (a04 : _root_.Aeneas.Std.U64) (a09 : _root_.Aeneas.Std.U64) (a14 : _root_.Aeneas.Std.U64) (a19 : _root_.Aeneas.Std.U64) (a24 : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.U64) :=
  _root_.Aeneas.Std.loop (fun (r, a00, a05, a10, a15, a20, a01, a06, a11, a16, a21, a02, a07, a12, a17, a22, a03, a08, a13, a18, a23, a04, a09, a14, a19, a24) => _root_.sha3.keccak_f1600_loop0.body rc r a00 a05 a10 a15 a20 a01 a06 a11 a16 a21 a02 a07 a12 a17 a22 a03 a08 a13 a18 a23 a04 a09 a14 a19 a24) (r, a00, a05, a10, a15, a20, a01, a06, a11, a16, a21, a02, a07, a12, a17, a22, a03, a08, a13, a18, a23, a04, a09, a14, a19, a24)

/-- `fn:sha3::keccak_f1600` -/
def keccak_f1600 (st : (_root_.Pion.FixedArray _root_.Aeneas.Std.U64)) (rc : (_root_.Pion.ImmArray _root_.Aeneas.Std.U64)) :
    _root_.Aeneas.Std.Result (_root_.Pion.FixedArray _root_.Aeneas.Std.U64) := do
  let a00 ← _root_.Pion.FixedArray.get st 0#i32
  let a01 ← _root_.Pion.FixedArray.get st 1#i32
  let a02 ← _root_.Pion.FixedArray.get st 2#i32
  let a03 ← _root_.Pion.FixedArray.get st 3#i32
  let a04 ← _root_.Pion.FixedArray.get st 4#i32
  let a05 ← _root_.Pion.FixedArray.get st 5#i32
  let a06 ← _root_.Pion.FixedArray.get st 6#i32
  let a07 ← _root_.Pion.FixedArray.get st 7#i32
  let a08 ← _root_.Pion.FixedArray.get st 8#i32
  let a09 ← _root_.Pion.FixedArray.get st 9#i32
  let a10 ← _root_.Pion.FixedArray.get st 10#i32
  let a11 ← _root_.Pion.FixedArray.get st 11#i32
  let a12 ← _root_.Pion.FixedArray.get st 12#i32
  let a13 ← _root_.Pion.FixedArray.get st 13#i32
  let a14 ← _root_.Pion.FixedArray.get st 14#i32
  let a15 ← _root_.Pion.FixedArray.get st 15#i32
  let a16 ← _root_.Pion.FixedArray.get st 16#i32
  let a17 ← _root_.Pion.FixedArray.get st 17#i32
  let a18 ← _root_.Pion.FixedArray.get st 18#i32
  let a19 ← _root_.Pion.FixedArray.get st 19#i32
  let a20 ← _root_.Pion.FixedArray.get st 20#i32
  let a21 ← _root_.Pion.FixedArray.get st 21#i32
  let a22 ← _root_.Pion.FixedArray.get st 22#i32
  let a23 ← _root_.Pion.FixedArray.get st 23#i32
  let a24 ← _root_.Pion.FixedArray.get st 24#i32
  let r := 0#i32
  let (r1, a001, a051, a101, a151, a201, a011, a061, a111, a161, a211, a021, a071, a121, a171, a221, a031, a081, a131, a181, a231, a041, a091, a141, a191, a241) ← _root_.sha3.keccak_f1600_loop0 rc r a00 a05 a10 a15 a20 a01 a06 a11 a16 a21 a02 a07 a12 a17 a22 a03 a08 a13 a18 a23 a04 a09 a14 a19 a24
  let st1 ← _root_.Pion.FixedArray.set st 0#i32 a001
  let st2 ← _root_.Pion.FixedArray.set st1 1#i32 a011
  let st3 ← _root_.Pion.FixedArray.set st2 2#i32 a021
  let st4 ← _root_.Pion.FixedArray.set st3 3#i32 a031
  let st5 ← _root_.Pion.FixedArray.set st4 4#i32 a041
  let st6 ← _root_.Pion.FixedArray.set st5 5#i32 a051
  let st7 ← _root_.Pion.FixedArray.set st6 6#i32 a061
  let st8 ← _root_.Pion.FixedArray.set st7 7#i32 a071
  let st9 ← _root_.Pion.FixedArray.set st8 8#i32 a081
  let st10 ← _root_.Pion.FixedArray.set st9 9#i32 a091
  let st11 ← _root_.Pion.FixedArray.set st10 10#i32 a101
  let st12 ← _root_.Pion.FixedArray.set st11 11#i32 a111
  let st13 ← _root_.Pion.FixedArray.set st12 12#i32 a121
  let st14 ← _root_.Pion.FixedArray.set st13 13#i32 a131
  let st15 ← _root_.Pion.FixedArray.set st14 14#i32 a141
  let st16 ← _root_.Pion.FixedArray.set st15 15#i32 a151
  let st17 ← _root_.Pion.FixedArray.set st16 16#i32 a161
  let st18 ← _root_.Pion.FixedArray.set st17 17#i32 a171
  let st19 ← _root_.Pion.FixedArray.set st18 18#i32 a181
  let st20 ← _root_.Pion.FixedArray.set st19 19#i32 a191
  let st21 ← _root_.Pion.FixedArray.set st20 20#i32 a201
  let st22 ← _root_.Pion.FixedArray.set st21 21#i32 a211
  let st23 ← _root_.Pion.FixedArray.set st22 22#i32 a221
  let st24 ← _root_.Pion.FixedArray.set st23 23#i32 a231
  let st25 ← _root_.Pion.FixedArray.set st24 24#i32 a241
  _root_.Aeneas.Std.Result.ok st25

end sha3
