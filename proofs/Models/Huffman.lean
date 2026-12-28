/- Models of functions of the package `huffman`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Huffman
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace huffman

/-- Pion struct `huffman::HuffDecodeTables`. -/
structure HuffDecodeTables where
  lut12 : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)
  left : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)
  right : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)
  leaf_sym : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)

/-- Pion `huffman::HuffmanError`. -/
abbrev HuffmanError := _root_.Pt.huffman.HuffmanError
@[match_pattern] abbrev HuffmanError.InvalidCode := @_root_.Pt.huffman.HuffmanError.InvalidCode
@[match_pattern] abbrev HuffmanError.InvalidPadding := @_root_.Pt.huffman.HuffmanError.InvalidPadding
@[match_pattern] abbrev HuffmanError.InvalidBounds := @_root_.Pt.huffman.HuffmanError.InvalidBounds
deriving instance _root_.BEq for _root_.Pt.huffman.HuffmanError
instance : _root_.Pion.Eq HuffmanError := { toBEq := _root_.inferInstance }

/-- `fn:huffman::huffman_table` -/
def huffman_table :
    _root_.Aeneas.Std.Result (_root_.Pion.ImmArray _root_.Aeneas.Std.U64) := do
  let tbl := (_root_.Pion.Array.ofList [523789#u64, 536868375#u64, 17179867292#u64, 17179867356#u64, 17179867420#u64, 17179867484#u64, 17179867548#u64, 17179867612#u64, 17179867676#u64, 1073740440#u64, 68719476510#u64, 17179867740#u64, 17179867804#u64, 68719476574#u64, 17179867868#u64, 17179867932#u64, 17179867996#u64, 17179868060#u64, 17179868124#u64, 17179868188#u64, 17179868252#u64, 17179868316#u64, 68719476638#u64, 17179868380#u64, 17179868444#u64, 17179868508#u64, 17179868572#u64, 17179868636#u64, 17179868700#u64, 17179868764#u64, 17179868828#u64, 17179868892#u64, 1286#u64, 65034#u64, 65098#u64, 261772#u64, 523853#u64, 1350#u64, 15880#u64, 130699#u64, 65162#u64, 65226#u64, 15944#u64, 130763#u64, 16008#u64, 1414#u64, 1478#u64, 1542#u64, 5#u64, 69#u64, 133#u64, 1606#u64, 1670#u64, 1734#u64, 1798#u64, 1862#u64, 1926#u64, 1990#u64, 5895#u64, 16072#u64, 2096911#u64, 2054#u64, 261836#u64, 65290#u64, 523917#u64, 2118#u64, 5959#u64, 6023#u64, 6087#u64, 6151#u64, 6215#u64, 6279#u64, 6343#u64, 6407#u64, 6471#u64, 6535#u64, 6599#u64, 6663#u64, 6727#u64, 6791#u64, 6855#u64, 6919#u64, 6983#u64, 7047#u64, 7111#u64, 7175#u64, 7239#u64, 7303#u64, 16136#u64, 7367#u64, 16200#u64, 523981#u64, 33553427#u64, 524045#u64, 1048334#u64, 2182#u64, 2096975#u64, 197#u64, 2246#u64, 261#u64, 2310#u64, 325#u64, 2374#u64, 2438#u64, 2502#u64, 389#u64, 7431#u64, 7495#u64, 2566#u64, 2630#u64, 2694#u64, 453#u64, 2758#u64, 7559#u64, 2822#u64, 517#u64, 581#u64, 2886#u64, 7623#u64, 7687#u64, 7751#u64, 7815#u64, 7879#u64, 2097039#u64, 130827#u64, 1048398#u64, 524109#u64, 17179868956#u64, 67107220#u64, 268432534#u64, 67107284#u64, 67107348#u64, 268432598#u64, 268432662#u64, 268432726#u64, 536868439#u64, 268432790#u64, 536868503#u64, 536868567#u64, 536868631#u64, 536868695#u64, 536868759#u64, 1073740504#u64, 536868823#u64, 1073740568#u64, 1073740632#u64, 268432854#u64, 536868887#u64, 1073740696#u64, 536868951#u64, 536869015#u64, 536869079#u64, 536869143#u64, 134215445#u64, 268432918#u64, 536869207#u64, 268432982#u64, 536869271#u64, 536869335#u64, 1073740760#u64, 268433046#u64, 134215509#u64, 67107412#u64, 268433110#u64, 268433174#u64, 536869399#u64, 536869463#u64, 134215573#u64, 536869527#u64, 268433238#u64, 268433302#u64, 1073740824#u64, 134215637#u64, 268433366#u64, 536869591#u64, 536869655#u64, 134215701#u64, 134215765#u64, 268433430#u64, 134215829#u64, 536869719#u64, 268433494#u64, 536869783#u64, 536869847#u64, 67107476#u64, 268433558#u64, 268433622#u64, 268433686#u64, 536869911#u64, 268433750#u64, 268433814#u64, 536869975#u64, 4294965274#u64, 4294965338#u64, 67107540#u64, 33553491#u64, 268433878#u64, 536870039#u64, 268433942#u64, 2147482393#u64, 4294965402#u64, 4294965466#u64, 4294965530#u64, 8589932443#u64, 8589932507#u64, 4294965594#u64, 1073740888#u64, 2147482457#u64, 33553555#u64, 134215893#u64, 4294965658#u64, 8589932571#u64, 8589932635#u64, 4294965722#u64, 8589932699#u64, 1073740952#u64, 134215957#u64, 134216021#u64, 4294965786#u64, 4294965850#u64, 17179869020#u64, 8589932763#u64, 8589932827#u64, 8589932891#u64, 67107604#u64, 1073741016#u64, 67107668#u64, 134216085#u64, 268434006#u64, 134216149#u64, 134216213#u64, 536870103#u64, 268434070#u64, 268434134#u64, 2147482521#u64, 2147482585#u64, 1073741080#u64, 1073741144#u64, 4294965914#u64, 536870167#u64, 4294965978#u64, 8589932955#u64, 4294966042#u64, 4294966106#u64, 8589933019#u64, 8589933083#u64, 8589933147#u64, 8589933211#u64, 8589933275#u64, 17179869084#u64, 8589933339#u64, 8589933403#u64, 8589933467#u64, 8589933531#u64, 8589933595#u64, 4294966170#u64] : (_root_.Pion.Array _root_.Aeneas.Std.U64))
  _root_.Aeneas.Std.Result.ok (_root_.Pion.ImmArray.from_array tbl)

/-- `fn:huffman::huffman_entry` -/
def huffman_entry (sym : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U64 := do
  let tbl ← _root_.huffman.huffman_table
  if ((_root_.Decidable.decide (sym >= 0#i32)) && (_root_.Decidable.decide (sym < 256#i32))) then
    let __t_1 ← _root_.Pion.ImmArray.get tbl sym
    _root_.Aeneas.Std.Result.ok __t_1
  else
    _root_.Aeneas.Std.Result.ok 0#u64

def huffman_encoded_len_with_loop0.body (input : _root_.Pion.Bytes) (tbl : (_root_.Pion.ImmArray _root_.Aeneas.Std.U64)) (i : _root_.Aeneas.Std.I32) (bits : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I64) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I64)) := do
  let __t ← _root_.Pion.Bytes.length input
  if i < __t then
    let __t_1 ← _root_.Pion.Bytes.get input i
    let __t_2 ← _root_.Pion.ImmArray.get tbl (_root_.Pion.U8.to_int __t_1)
    let bits1 := (_root_.Pion.I64.add bits (_root_.Pion.U64.to_int64 (_root_.Pion.U64.band __t_2 63#u64)))
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, bits1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, bits))

def huffman_encoded_len_with_loop0 (input : _root_.Pion.Bytes) (tbl : (_root_.Pion.ImmArray _root_.Aeneas.Std.U64)) (i : _root_.Aeneas.Std.I32) (bits : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I64) :=
  _root_.Aeneas.Std.loop (fun (i, bits) => _root_.huffman.huffman_encoded_len_with_loop0.body input tbl i bits) (i, bits)

/-- `fn:huffman::huffman_encoded_len_with` -/
def huffman_encoded_len_with (input : _root_.Pion.Bytes) (tbl : (_root_.Pion.ImmArray _root_.Aeneas.Std.U64)) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let bits := 0#i64
  let i := 0#i32
  let (i1, bits1) ← _root_.huffman.huffman_encoded_len_with_loop0 input tbl i bits
  let __t_3 ← _root_.Pion.I64.shr_i32 (_root_.Pion.I64.add bits1 7#i64) 3#i32
  _root_.Aeneas.Std.Result.ok (_root_.Pion.I64.to_int __t_3)

/-- `fn:huffman::huffman_encoded_len` -/
def huffman_encoded_len (input : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  let __t ← _root_.huffman.huffman_table
  let __t_1 ← _root_.huffman.huffman_encoded_len_with input __t
  _root_.Aeneas.Std.Result.ok __t_1

def encode_bounded_loop0.body (input : _root_.Pion.Bytes) (tbl : (_root_.Pion.ImmArray _root_.Aeneas.Std.U64)) (max_end : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) (nbits : _root_.Aeneas.Std.I32) (opos : _root_.Aeneas.Std.I32) (dst : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Sum (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes))) := do
  let __t_2 ← _root_.Pion.Bytes.length input
  if i < __t_2 then
    let __t_3 ← _root_.Pion.Bytes.get input i
    let p ← _root_.Pion.ImmArray.get tbl (_root_.Pion.U8.to_int __t_3)
    let l := (_root_.Pion.U64.to_int (_root_.Pion.U64.band p 63#u64))
    let __t_5 ← _root_.Pion.U64.shl_i32 acc l
    let __t_6 ← _root_.Pion.U64.shr p 6#u64
    let acc1 := (_root_.Pion.U64.bor __t_5 __t_6)
    let nbits1 := (_root_.Pion.I32.add nbits l)
    let __s : (_root_.Sum (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Pion.Bytes × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) ← do
      if nbits1 >= 32#i32 then
        if (_root_.Pion.I32.add opos 4#i32) > max_end then
          _root_.Aeneas.Std.Result.ok (.inl ((-1)#i32, dst))
        else
          let shift := (_root_.Pion.I32.sub nbits1 32#i32)
          let w ← _root_.Pion.U64.shr_i32 acc1 shift
          let __t_8 := opos
          let __t_9 ← _root_.Pion.U64.shr w 24#u64
          let dst1 ← _root_.Pion.Bytes.set dst __t_8 (_root_.Pion.I32.to_byte (_root_.Pion.U64.to_int (_root_.Pion.U64.band __t_9 255#u64)))
          let __t_11 := (_root_.Pion.I32.add opos 1#i32)
          let __t_12 ← _root_.Pion.U64.shr w 16#u64
          let dst2 ← _root_.Pion.Bytes.set dst1 __t_11 (_root_.Pion.I32.to_byte (_root_.Pion.U64.to_int (_root_.Pion.U64.band __t_12 255#u64)))
          let __t_14 := (_root_.Pion.I32.add opos 2#i32)
          let __t_15 ← _root_.Pion.U64.shr w 8#u64
          let dst3 ← _root_.Pion.Bytes.set dst2 __t_14 (_root_.Pion.I32.to_byte (_root_.Pion.U64.to_int (_root_.Pion.U64.band __t_15 255#u64)))
          let __t_17 := (_root_.Pion.I32.add opos 3#i32)
          let dst4 ← _root_.Pion.Bytes.set dst3 __t_17 (_root_.Pion.I32.to_byte (_root_.Pion.U64.to_int (_root_.Pion.U64.band w 255#u64)))
          let opos1 := (_root_.Pion.I32.add opos 4#i32)
          let nbits2 := shift
          _root_.Aeneas.Std.Result.ok (.inr (dst4, opos1, nbits2))
      else
        _root_.Aeneas.Std.Result.ok (.inr (dst, opos, nbits1))
    match __s with
    | .inl __r => _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl __r))
    | .inr (dst5, opos2, nbits3) =>
      let i1 := (_root_.Pion.I32.add i 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, acc1, nbits3, opos2, dst5))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (i, acc, nbits, opos, dst)))

def encode_bounded_loop0 (input : _root_.Pion.Bytes) (tbl : (_root_.Pion.ImmArray _root_.Aeneas.Std.U64)) (max_end : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) (nbits : _root_.Aeneas.Std.I32) (opos : _root_.Aeneas.Std.I32) (dst : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) :=
  _root_.Aeneas.Std.loop (fun (i, acc, nbits, opos, dst) => _root_.huffman.encode_bounded_loop0.body input tbl max_end i acc nbits opos dst) (i, acc, nbits, opos, dst)

def encode_bounded_loop1.body (max_end : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) (nbits : _root_.Aeneas.Std.I32) (opos : _root_.Aeneas.Std.I32) (dst : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Sum (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes))) := do
  if nbits >= 8#i32 then
    if opos >= max_end then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl ((-1)#i32, dst)))
    else
      let nbits1 := (_root_.Pion.I32.sub nbits 8#i32)
      let __t_19 := opos
      let __t_20 ← _root_.Pion.U64.shr_i32 acc nbits1
      let dst1 ← _root_.Pion.Bytes.set dst __t_19 (_root_.Pion.I32.to_byte (_root_.Pion.U64.to_int (_root_.Pion.U64.band __t_20 255#u64)))
      let opos1 := (_root_.Pion.I32.add opos 1#i32)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (nbits1, opos1, dst1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (nbits, opos, dst)))

def encode_bounded_loop1 (max_end : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) (nbits : _root_.Aeneas.Std.I32) (opos : _root_.Aeneas.Std.I32) (dst : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) :=
  _root_.Aeneas.Std.loop (fun (nbits, opos, dst) => _root_.huffman.encode_bounded_loop1.body max_end acc nbits opos dst) (nbits, opos, dst)

/-- `fn:huffman::encode_bounded` -/
def encode_bounded (input : _root_.Pion.Bytes) (dst : _root_.Pion.Bytes) (dst_off : _root_.Aeneas.Std.I32) (max_end : _root_.Aeneas.Std.I32) (tbl : (_root_.Pion.ImmArray _root_.Aeneas.Std.U64)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) := do
  let __t_1 ← do
    if dst_off < 0#i32 then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t ← _root_.Pion.Bytes.length dst
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (max_end > __t))
  if (__t_1 || (_root_.Decidable.decide (dst_off > max_end))) then
    _root_.Aeneas.Std.Result.ok ((-1)#i32, dst)
  else
    let acc := 0#u64
    let nbits := 0#i32
    let opos := dst_off
    let i := 0#i32
    let __s ← _root_.huffman.encode_bounded_loop0 input tbl max_end i acc nbits opos dst
    match __s with
    | .inl __r => _root_.Aeneas.Std.Result.ok __r
    | .inr (i1, acc1, nbits1, opos1, dst1) =>
      let __s1 ← _root_.huffman.encode_bounded_loop1 max_end acc1 nbits1 opos1 dst1
      match __s1 with
      | .inl __r1 => _root_.Aeneas.Std.Result.ok __r1
      | .inr (nbits2, opos2, dst2) =>
        if nbits2 > 0#i32 then
          if opos2 >= max_end then
            _root_.Aeneas.Std.Result.ok ((-1)#i32, dst2)
          else
            let pad := (_root_.Pion.I32.sub 8#i32 nbits2)
            let __t_22 := opos2
            let __t_23 ← _root_.Pion.U64.shl_i32 acc1 pad
            let __t_24 ← _root_.Pion.U64.shl_i32 1#u64 pad
            let dst3 ← _root_.Pion.Bytes.set dst2 __t_22 (_root_.Pion.I32.to_byte (_root_.Pion.U64.to_int (_root_.Pion.U64.band (_root_.Pion.U64.bor __t_23 (_root_.Pion.U64.sub __t_24 1#u64)) 255#u64)))
            let opos3 := (_root_.Pion.I32.add opos2 1#i32)
            _root_.Aeneas.Std.Result.ok ((_root_.Pion.I32.sub opos3 dst_off), dst3)
        else
          _root_.Aeneas.Std.Result.ok ((_root_.Pion.I32.sub opos2 dst_off), dst2)

/-- `fn:huffman::huffman_encode_into` -/
def huffman_encode_into (input : _root_.Pion.Bytes) (dst : _root_.Pion.Bytes) (dst_off : _root_.Aeneas.Std.I32) (tbl : (_root_.Pion.ImmArray _root_.Aeneas.Std.U64)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) := do
  let __t ← _root_.Pion.Bytes.length dst
  let (__t_2, dst1) ← _root_.huffman.encode_bounded input dst dst_off __t tbl
  _root_.Aeneas.Std.Result.ok (__t_2, dst1)

/-- `fn:huffman::huffman_encode_if_shorter` -/
def huffman_encode_if_shorter (input : _root_.Pion.Bytes) (dst : _root_.Pion.Bytes) (dst_off : _root_.Aeneas.Std.I32) (tbl : (_root_.Pion.ImmArray _root_.Aeneas.Std.U64)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) := do
  let rlen ← _root_.Pion.Bytes.length input
  let __t_2 ← do
    if ((_root_.Decidable.decide (rlen <= 1#i32)) || (_root_.Decidable.decide (dst_off < 0#i32))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t_1 ← _root_.Pion.Bytes.length dst
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide ((_root_.Pion.I32.sub rlen 1#i32) > (_root_.Pion.I32.sub __t_1 dst_off)))
  if __t_2 then
    _root_.Aeneas.Std.Result.ok ((-1)#i32, dst)
  else
    let (__t_4, dst1) ← _root_.huffman.encode_bounded input dst dst_off (_root_.Pion.I32.sub (_root_.Pion.I32.add dst_off rlen) 1#i32) tbl
    _root_.Aeneas.Std.Result.ok (__t_4, dst1)

/-- `fn:huffman::huffman_encode` -/
def huffman_encode (input : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result _root_.Pion.Bytes := do
  let tbl ← _root_.huffman.huffman_table
  let out_len ← _root_.huffman.huffman_encoded_len_with input tbl
  if out_len = 0#i32 then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Bytes.new 0#i32)
  else
    let out := (_root_.Pion.Bytes.new out_len)
    let (__u, out1) ← _root_.huffman.huffman_encode_into input out 0#i32 tbl
    _root_.Aeneas.Std.Result.ok out1

def HuffDecodeTables.new_loop1.body (code : _root_.Aeneas.Std.U64) (b : _root_.Aeneas.Std.I32) (left : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (cur : _root_.Aeneas.Std.I32) (nc : _root_.Aeneas.Std.I32) (right : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))) := do
  if b >= 0#i32 then
    let __t_3 ← _root_.Pion.U64.shr_i32 code b
    let (left1, nc1, cur1, right1) ← do
      if (_root_.Pion.U64.band __t_3 1#u64) = 0#u64 then
        let __t_4 ← _root_.Pion.FixedArray.get left cur
        let (left2, nc2) ← do
          if __t_4 < 0#i32 then
            let __t_5 := cur
            let left3 ← _root_.Pion.FixedArray.set left __t_5 nc
            let nc3 := (_root_.Pion.I32.add nc 1#i32)
            _root_.Aeneas.Std.Result.ok (left3, nc3)
          else
            _root_.Aeneas.Std.Result.ok (left, nc)
        let cur2 ← _root_.Pion.FixedArray.get left2 cur
        _root_.Aeneas.Std.Result.ok (left2, nc2, cur2, right)
      else
        let __t_8 ← _root_.Pion.FixedArray.get right cur
        let (right2, nc4) ← do
          if __t_8 < 0#i32 then
            let __t_9 := cur
            let right3 ← _root_.Pion.FixedArray.set right __t_9 nc
            let nc5 := (_root_.Pion.I32.add nc 1#i32)
            _root_.Aeneas.Std.Result.ok (right3, nc5)
          else
            _root_.Aeneas.Std.Result.ok (right, nc)
        let cur3 ← _root_.Pion.FixedArray.get right2 cur
        _root_.Aeneas.Std.Result.ok (left, nc4, cur3, right2)
    let b1 := (_root_.Pion.I32.sub b 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (b1, left1, cur1, nc1, right1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (b, left, cur, nc, right))

def HuffDecodeTables.new_loop1 (code : _root_.Aeneas.Std.U64) (b : _root_.Aeneas.Std.I32) (left : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (cur : _root_.Aeneas.Std.I32) (nc : _root_.Aeneas.Std.I32) (right : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (b, left, cur, nc, right) => _root_.huffman.HuffDecodeTables.new_loop1.body code b left cur nc right) (b, left, cur, nc, right)

def HuffDecodeTables.new_loop0.body (tbl : (_root_.Pion.ImmArray _root_.Aeneas.Std.U64)) (sym : _root_.Aeneas.Std.I32) (left : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (nc : _root_.Aeneas.Std.I32) (right : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (leaf_sym : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))) := do
  if sym < 256#i32 then
    let p ← _root_.Pion.ImmArray.get tbl sym
    let code ← _root_.Pion.U64.shr p 6#u64
    let cur := 0#i32
    let b := (_root_.Pion.I32.sub (_root_.Pion.U64.to_int (_root_.Pion.U64.band p 63#u64)) 1#i32)
    let (b1, left1, cur1, nc1, right1) ← _root_.huffman.HuffDecodeTables.new_loop1 code b left cur nc right
    let __t_12 := cur1
    let leaf_sym1 ← _root_.Pion.FixedArray.set leaf_sym __t_12 sym
    let sym1 := (_root_.Pion.I32.add sym 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (sym1, left1, nc1, right1, leaf_sym1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (sym, left, nc, right, leaf_sym))

def HuffDecodeTables.new_loop0 (tbl : (_root_.Pion.ImmArray _root_.Aeneas.Std.U64)) (sym : _root_.Aeneas.Std.I32) (left : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (nc : _root_.Aeneas.Std.I32) (right : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (leaf_sym : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (sym, left, nc, right, leaf_sym) => _root_.huffman.HuffDecodeTables.new_loop0.body tbl sym left nc right leaf_sym) (sym, left, nc, right, leaf_sym)

def HuffDecodeTables.new_loop2.body (eb : _root_.Aeneas.Std.I32) (right : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (ec : _root_.Aeneas.Std.I32) (nc : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) := do
  if eb < 30#i32 then
    let __t_14 ← _root_.Pion.FixedArray.get right ec
    let (right1, nc1) ← do
      if __t_14 < 0#i32 then
        let __t_15 := ec
        let right2 ← _root_.Pion.FixedArray.set right __t_15 nc
        let nc2 := (_root_.Pion.I32.add nc 1#i32)
        _root_.Aeneas.Std.Result.ok (right2, nc2)
      else
        _root_.Aeneas.Std.Result.ok (right, nc)
    let ec1 ← _root_.Pion.FixedArray.get right1 ec
    let eb1 := (_root_.Pion.I32.add eb 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (eb1, right1, ec1, nc1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (eb, right, ec, nc))

def HuffDecodeTables.new_loop2 (eb : _root_.Aeneas.Std.I32) (right : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (ec : _root_.Aeneas.Std.I32) (nc : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32) × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun (eb, right, ec, nc) => _root_.huffman.HuffDecodeTables.new_loop2.body eb right ec nc) (eb, right, ec, nc)

def HuffDecodeTables.new_loop4.body (idx : _root_.Aeneas.Std.I32) (left : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (right : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (leaf_sym : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (k : _root_.Aeneas.Std.I32) (cur_1 : _root_.Aeneas.Std.I32) (s1 : _root_.Aeneas.Std.I32) (l1 : _root_.Aeneas.Std.I32) (s2 : _root_.Aeneas.Std.I32) (l2 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32)) := do
  if k >= 0#i32 then
    let __t_20 ← _root_.Pion.I32.shr idx k
    let __t_23 ← do
      if (_root_.Pion.I32.band __t_20 1#i32) = 0#i32 then
        let __t_21 ← _root_.Pion.FixedArray.get left cur_1
        _root_.Aeneas.Std.Result.ok __t_21
      else
        let __t_22 ← _root_.Pion.FixedArray.get right cur_1
        _root_.Aeneas.Std.Result.ok __t_22
    let cur_11 := __t_23
    if cur_11 < 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (k, cur_11, s1, l1, s2, l2))
    else
      let ls ← _root_.Pion.FixedArray.get leaf_sym cur_11
      if ls >= 0#i32 then
        if s1 < 0#i32 then
          let s11 := ls
          let l11 := (_root_.Pion.I32.sub 12#i32 k)
          let cur_12 := 0#i32
          let k1 := (_root_.Pion.I32.sub k 1#i32)
          _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (k1, cur_12, s11, l11, s2, l2))
        else
          let s21 := ls
          let l21 := (_root_.Pion.I32.sub 12#i32 k)
          _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (k, cur_11, s1, l1, s21, l21))
      else
        let k2 := (_root_.Pion.I32.sub k 1#i32)
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (k2, cur_11, s1, l1, s2, l2))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (k, cur_1, s1, l1, s2, l2))

def HuffDecodeTables.new_loop4 (idx : _root_.Aeneas.Std.I32) (left : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (right : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (leaf_sym : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (k : _root_.Aeneas.Std.I32) (cur_1 : _root_.Aeneas.Std.I32) (s1 : _root_.Aeneas.Std.I32) (l1 : _root_.Aeneas.Std.I32) (s2 : _root_.Aeneas.Std.I32) (l2 : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32) :=
  _root_.Aeneas.Std.loop (fun (k, cur_1, s1, l1, s2, l2) => _root_.huffman.HuffDecodeTables.new_loop4.body idx left right leaf_sym k cur_1 s1 l1 s2 l2) (k, cur_1, s1, l1, s2, l2)

def HuffDecodeTables.new_loop3.body (left : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (right : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (leaf_sym : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (idx : _root_.Aeneas.Std.I32) (lut12 : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))) := do
  if idx < 4096#i32 then
    let cur_1 := 0#i32
    let s1 := (-1)#i32
    let l1 := 0#i32
    let s2 := (-1)#i32
    let l2 := 0#i32
    let k := 11#i32
    let (k1, cur_11, s11, l11, s21, l21) ← _root_.huffman.HuffDecodeTables.new_loop4 idx left right leaf_sym k cur_1 s1 l1 s2 l2
    let lut121 ← do
      if s11 >= 0#i32 then
        let __t_25 := idx
        let __t_31 ← do
          if s21 >= 0#i32 then
            let __t_26 ← _root_.Pion.I32.shl s21 16#i32
            let __t_27 ← _root_.Pion.I32.shl s11 8#i32
            let __t_28 ← _root_.Pion.I32.shl l11 4#i32
            _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor (_root_.Pion.I32.bor (_root_.Pion.I32.bor (_root_.Pion.I32.bor 16777216#i32 __t_26) __t_27) __t_28) l21)
          else
            let __t_29 ← _root_.Pion.I32.shl s11 8#i32
            let __t_30 ← _root_.Pion.I32.shl l11 4#i32
            _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.bor (_root_.Pion.I32.bor __t_29 __t_30) l11)
        let lut122 ← _root_.Pion.FixedArray.set lut12 __t_25 __t_31
        _root_.Aeneas.Std.Result.ok lut122
      else
        _root_.Aeneas.Std.Result.ok lut12
    let idx1 := (_root_.Pion.I32.add idx 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (idx1, lut121))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (idx, lut12))

def HuffDecodeTables.new_loop3 (left : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (right : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (leaf_sym : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) (idx : _root_.Aeneas.Std.I32) (lut12 : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (idx, lut12) => _root_.huffman.HuffDecodeTables.new_loop3.body left right leaf_sym idx lut12) (idx, lut12)

/-- `fn:huffman::HuffDecodeTables::new` -/
def HuffDecodeTables.new :
    _root_.Aeneas.Std.Result _root_.huffman.HuffDecodeTables := do
  let tbl ← _root_.huffman.huffman_table
  let left := (_root_.Pion.FixedArray.make 520#i32 (-1)#i32 : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))
  let right := (_root_.Pion.FixedArray.make 520#i32 (-1)#i32 : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))
  let leaf_sym := (_root_.Pion.FixedArray.make 520#i32 (-1)#i32 : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))
  let nc := 1#i32
  let sym := 0#i32
  let (sym1, left1, nc1, right1, leaf_sym1) ← _root_.huffman.HuffDecodeTables.new_loop0 tbl sym left nc right leaf_sym
  let ec := 0#i32
  let eb := 0#i32
  let (eb1, right2, ec1, nc2) ← _root_.huffman.HuffDecodeTables.new_loop2 eb right1 ec nc1
  let __t_18 := ec1
  let leaf_sym2 ← _root_.Pion.FixedArray.set leaf_sym1 __t_18 256#i32
  let lut12 := (_root_.Pion.FixedArray.make 4096#i32 0#i32 : (_root_.Pion.FixedArray _root_.Aeneas.Std.I32))
  let idx := 0#i32
  let (idx1, lut121) ← _root_.huffman.HuffDecodeTables.new_loop3 left1 right2 leaf_sym2 idx lut12
  _root_.Aeneas.Std.Result.ok (_root_.huffman.HuffDecodeTables.mk lut121 left1 right2 leaf_sym2)

def huffman_decode_into_loop1.body («end» : _root_.Aeneas.Std.I32) (input : _root_.Pion.Bytes) (nbits : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64)) := do
  if ((_root_.Decidable.decide (nbits <= 56#i32)) && (_root_.Decidable.decide (i < «end»))) then
    let __t_15 ← _root_.Pion.Bytes.get input i
    let __t_16 ← _root_.Pion.U64.shl_i32 (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.U8.to_int __t_15))) (_root_.Pion.I32.sub 56#i32 nbits)
    let acc1 := (_root_.Pion.U64.bor acc __t_16)
    let nbits1 := (_root_.Pion.I32.add nbits 8#i32)
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (nbits1, i1, acc1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (nbits, i, acc))

def huffman_decode_into_loop1 («end» : _root_.Aeneas.Std.I32) (input : _root_.Pion.Bytes) (nbits : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64) :=
  _root_.Aeneas.Std.loop (fun (nbits, i, acc) => _root_.huffman.huffman_decode_into_loop1.body «end» input nbits i acc) (nbits, i, acc)

def huffman_decode_into_loop2.body (tbl : _root_.huffman.HuffDecodeTables) (nbits : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) (opos : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if nbits >= 24#i32 then
    let __t_17 ← _root_.Pion.U64.shr acc 52#u64
    let e0 ← _root_.Pion.FixedArray.get tbl.lut12 (_root_.Pion.U64.to_int __t_17)
    if e0 = 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (nbits, acc, opos, out))
    else
      let b0 := (_root_.Pion.I32.band e0 15#i32)
      let __t_19 := opos
      let __t_20 ← _root_.Pion.I32.shr e0 8#i32
      let out1 ← _root_.Pion.Bytes.set out __t_19 (_root_.Pion.I32.to_byte (_root_.Pion.I32.band __t_20 255#i32))
      let (out2, opos1) ← do
        if (_root_.Pion.I32.band e0 16777216#i32) ≠ 0#i32 then
          let __t_22 := (_root_.Pion.I32.add opos 1#i32)
          let __t_23 ← _root_.Pion.I32.shr e0 16#i32
          let out3 ← _root_.Pion.Bytes.set out1 __t_22 (_root_.Pion.I32.to_byte (_root_.Pion.I32.band __t_23 255#i32))
          let opos2 := (_root_.Pion.I32.add opos 2#i32)
          _root_.Aeneas.Std.Result.ok (out3, opos2)
        else
          let opos3 := (_root_.Pion.I32.add opos 1#i32)
          _root_.Aeneas.Std.Result.ok (out1, opos3)
      let acc1 ← _root_.Pion.U64.shl_i32 acc b0
      let nbits1 := (_root_.Pion.I32.sub nbits b0)
      let __t_26 ← _root_.Pion.U64.shr acc1 52#u64
      let e1 ← _root_.Pion.FixedArray.get tbl.lut12 (_root_.Pion.U64.to_int __t_26)
      if e1 = 0#i32 then
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (nbits1, acc1, opos1, out2))
      else
        let b1 := (_root_.Pion.I32.band e1 15#i32)
        let __t_28 := opos1
        let __t_29 ← _root_.Pion.I32.shr e1 8#i32
        let out4 ← _root_.Pion.Bytes.set out2 __t_28 (_root_.Pion.I32.to_byte (_root_.Pion.I32.band __t_29 255#i32))
        let (out5, opos4) ← do
          if (_root_.Pion.I32.band e1 16777216#i32) ≠ 0#i32 then
            let __t_31 := (_root_.Pion.I32.add opos1 1#i32)
            let __t_32 ← _root_.Pion.I32.shr e1 16#i32
            let out6 ← _root_.Pion.Bytes.set out4 __t_31 (_root_.Pion.I32.to_byte (_root_.Pion.I32.band __t_32 255#i32))
            let opos5 := (_root_.Pion.I32.add opos1 2#i32)
            _root_.Aeneas.Std.Result.ok (out6, opos5)
          else
            let opos6 := (_root_.Pion.I32.add opos1 1#i32)
            _root_.Aeneas.Std.Result.ok (out4, opos6)
        let acc2 ← _root_.Pion.U64.shl_i32 acc1 b1
        let nbits2 := (_root_.Pion.I32.sub nbits1 b1)
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (nbits2, acc2, opos4, out5))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (nbits, acc, opos, out))

def huffman_decode_into_loop2 (tbl : _root_.huffman.HuffDecodeTables) (nbits : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) (opos : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (nbits, acc, opos, out) => _root_.huffman.huffman_decode_into_loop2.body tbl nbits acc opos out) (nbits, acc, opos, out)

def huffman_decode_into_loop4.body («end» : _root_.Aeneas.Std.I32) (input : _root_.Pion.Bytes) (nbits : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64)) := do
  if ((_root_.Decidable.decide (nbits <= 56#i32)) && (_root_.Decidable.decide (i < «end»))) then
    let __t_44 ← _root_.Pion.Bytes.get input i
    let __t_45 ← _root_.Pion.U64.shl_i32 (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.U8.to_int __t_44))) (_root_.Pion.I32.sub 56#i32 nbits)
    let acc1 := (_root_.Pion.U64.bor acc __t_45)
    let nbits1 := (_root_.Pion.I32.add nbits 8#i32)
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (nbits1, i1, acc1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (nbits, i, acc))

def huffman_decode_into_loop4 («end» : _root_.Aeneas.Std.I32) (input : _root_.Pion.Bytes) (nbits : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64) :=
  _root_.Aeneas.Std.loop (fun (nbits, i, acc) => _root_.huffman.huffman_decode_into_loop4.body «end» input nbits i acc) (nbits, i, acc)

def huffman_decode_into_loop5.body (tbl : _root_.huffman.HuffDecodeTables) (consumed : _root_.Aeneas.Std.I32) (nbits : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) (cur : _root_.Aeneas.Std.I32) (opos : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) (found : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Bool) (_root_.Sum (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Bool))) := do
  if consumed < nbits then
    let __t_46 ← _root_.Pion.U64.shr_i32 acc (_root_.Pion.I32.sub 63#i32 consumed)
    let __t_49 ← do
      if (_root_.Pion.U64.to_int (_root_.Pion.U64.band __t_46 1#u64)) = 0#i32 then
        let __t_47 ← _root_.Pion.FixedArray.get tbl.left cur
        _root_.Aeneas.Std.Result.ok __t_47
      else
        let __t_48 ← _root_.Pion.FixedArray.get tbl.right cur
        _root_.Aeneas.Std.Result.ok __t_48
    let cur1 := __t_49
    let consumed1 := (_root_.Pion.I32.add consumed 1#i32)
    if cur1 < 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl ((-1)#i32, out)))
    else
      let ls ← _root_.Pion.FixedArray.get tbl.leaf_sym cur1
      if ls >= 0#i32 then
        if ls = 256#i32 then
          _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl ((-1)#i32, out)))
        else
          let __t_51 := opos
          let out1 ← _root_.Pion.Bytes.set out __t_51 (_root_.Pion.I32.to_byte ls)
          let opos1 := (_root_.Pion.I32.add opos 1#i32)
          let acc1 ← _root_.Pion.U64.shl_i32 acc consumed1
          let nbits1 := (_root_.Pion.I32.sub nbits consumed1)
          let found1 := _root_.Bool.true
          _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (consumed1, nbits1, acc1, cur1, opos1, out1, found1)))
      else
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (consumed1, nbits, acc, cur1, opos, out, found))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (consumed, nbits, acc, cur, opos, out, found)))

def huffman_decode_into_loop5 (tbl : _root_.huffman.HuffDecodeTables) (consumed : _root_.Aeneas.Std.I32) (nbits : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) (cur : _root_.Aeneas.Std.I32) (opos : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) (found : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Bool)) :=
  _root_.Aeneas.Std.loop (fun (consumed, nbits, acc, cur, opos, out, found) => _root_.huffman.huffman_decode_into_loop5.body tbl consumed nbits acc cur opos out found) (consumed, nbits, acc, cur, opos, out, found)

def huffman_decode_into_loop3.body (tbl : _root_.huffman.HuffDecodeTables) («end» : _root_.Aeneas.Std.I32) (input : _root_.Pion.Bytes) (nbits : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) (opos : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32) (_root_.Sum (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32))) := do
  if nbits >= 12#i32 then
    let __t_35 ← _root_.Pion.U64.shr acc 52#u64
    let e ← _root_.Pion.FixedArray.get tbl.lut12 (_root_.Pion.U64.to_int __t_35)
    if e ≠ 0#i32 then
      let bits := (_root_.Pion.I32.band e 15#i32)
      let __t_37 := opos
      let __t_38 ← _root_.Pion.I32.shr e 8#i32
      let out1 ← _root_.Pion.Bytes.set out __t_37 (_root_.Pion.I32.to_byte (_root_.Pion.I32.band __t_38 255#i32))
      let (out2, opos1) ← do
        if (_root_.Pion.I32.band e 16777216#i32) ≠ 0#i32 then
          let __t_40 := (_root_.Pion.I32.add opos 1#i32)
          let __t_41 ← _root_.Pion.I32.shr e 16#i32
          let out3 ← _root_.Pion.Bytes.set out1 __t_40 (_root_.Pion.I32.to_byte (_root_.Pion.I32.band __t_41 255#i32))
          let opos2 := (_root_.Pion.I32.add opos 2#i32)
          _root_.Aeneas.Std.Result.ok (out3, opos2)
        else
          let opos3 := (_root_.Pion.I32.add opos 1#i32)
          _root_.Aeneas.Std.Result.ok (out1, opos3)
      let acc1 ← _root_.Pion.U64.shl_i32 acc bits
      let nbits1 := (_root_.Pion.I32.sub nbits bits)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (nbits1, acc1, opos1, out2, i))
    else
      let (nbits2, i1, acc2) ← _root_.huffman.huffman_decode_into_loop4 «end» input nbits i acc
      let cur := 0#i32
      let consumed := 0#i32
      let found := _root_.Bool.false
      let __s ← _root_.huffman.huffman_decode_into_loop5 tbl consumed nbits2 acc2 cur opos out found
      match __s with
      | .inl __r => _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl __r))
      | .inr (consumed1, nbits3, acc3, cur1, opos4, out4, found1) =>
        if (!found1) then
          _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl ((-2)#i32, out4)))
        else
          _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (nbits3, acc3, opos4, out4, i1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (nbits, acc, opos, out, i)))

def huffman_decode_into_loop3 (tbl : _root_.huffman.HuffDecodeTables) («end» : _root_.Aeneas.Std.I32) (input : _root_.Pion.Bytes) (nbits : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) (opos : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes × _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (nbits, acc, opos, out, i) => _root_.huffman.huffman_decode_into_loop3.body tbl «end» input nbits acc opos out i) (nbits, acc, opos, out, i)

def huffman_decode_into_loop0.body («end» : _root_.Aeneas.Std.I32) (input : _root_.Pion.Bytes) (tbl : _root_.huffman.HuffDecodeTables) (nbits : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) (opos : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Sum (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes))) := do
  if _root_.Bool.true then
    let (acc1, nbits1, i1) ← do
      if ((_root_.Decidable.decide (nbits <= 32#i32)) && (_root_.Decidable.decide ((_root_.Pion.I32.add i 4#i32) <= «end»))) then
        let __t_7 ← _root_.Pion.Bytes.get input i
        let __t_8 ← _root_.Pion.I32.shl (_root_.Pion.U8.to_int __t_7) 24#i32
        let __t_9 ← _root_.Pion.Bytes.get input (_root_.Pion.I32.add i 1#i32)
        let __t_10 ← _root_.Pion.I32.shl (_root_.Pion.U8.to_int __t_9) 16#i32
        let __t_11 ← _root_.Pion.Bytes.get input (_root_.Pion.I32.add i 2#i32)
        let __t_12 ← _root_.Pion.I32.shl (_root_.Pion.U8.to_int __t_11) 8#i32
        let __t_13 ← _root_.Pion.Bytes.get input (_root_.Pion.I32.add i 3#i32)
        let w := (_root_.Pion.U64.band (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.I32.bor (_root_.Pion.I32.bor (_root_.Pion.I32.bor __t_8 __t_10) __t_12) (_root_.Pion.U8.to_int __t_13)))) 4294967295#u64)
        let __t_14 ← _root_.Pion.U64.shl_i32 w (_root_.Pion.I32.sub 32#i32 nbits)
        let acc2 := (_root_.Pion.U64.bor acc __t_14)
        let nbits2 := (_root_.Pion.I32.add nbits 32#i32)
        let i2 := (_root_.Pion.I32.add i 4#i32)
        _root_.Aeneas.Std.Result.ok (acc2, nbits2, i2)
      else
        _root_.Aeneas.Std.Result.ok (acc, nbits, i)
    let (nbits3, i3, acc3) ← _root_.huffman.huffman_decode_into_loop1 «end» input nbits1 i1 acc1
    if nbits3 < 12#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (nbits3, i3, acc3, opos, out)))
    else
      let (nbits4, acc4, opos1, out1) ← _root_.huffman.huffman_decode_into_loop2 tbl nbits3 acc3 opos out
      let __s ← _root_.huffman.huffman_decode_into_loop3 tbl «end» input nbits4 acc4 opos1 out1 i3
      match __s with
      | .inl __r => _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl __r))
      | .inr (nbits5, acc5, opos2, out2, i4) =>
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (nbits5, i4, acc5, opos2, out2))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (nbits, i, acc, opos, out)))

def huffman_decode_into_loop0 («end» : _root_.Aeneas.Std.I32) (input : _root_.Pion.Bytes) (tbl : _root_.huffman.HuffDecodeTables) (nbits : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) (opos : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) :=
  _root_.Aeneas.Std.loop (fun (nbits, i, acc, opos, out) => _root_.huffman.huffman_decode_into_loop0.body «end» input tbl nbits i acc opos out) (nbits, i, acc, opos, out)

def huffman_decode_into_loop6.body (tbl : _root_.huffman.HuffDecodeTables) (nbits : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) (opos : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if nbits >= 5#i32 then
    let __t_54 ← _root_.Pion.U64.shr acc 52#u64
    let e_1 ← _root_.Pion.FixedArray.get tbl.lut12 (_root_.Pion.U64.to_int __t_54)
    if e_1 = 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (nbits, acc, opos, out))
    else
      let __t_56 ← _root_.Pion.I32.shr e_1 4#i32
      let l1 := (_root_.Pion.I32.band __t_56 15#i32)
      if l1 > nbits then
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (nbits, acc, opos, out))
      else
        let __t_57 := opos
        let __t_58 ← _root_.Pion.I32.shr e_1 8#i32
        let out1 ← _root_.Pion.Bytes.set out __t_57 (_root_.Pion.I32.to_byte (_root_.Pion.I32.band __t_58 255#i32))
        let opos1 := (_root_.Pion.I32.add opos 1#i32)
        let acc1 ← _root_.Pion.U64.shl_i32 acc l1
        let nbits1 := (_root_.Pion.I32.sub nbits l1)
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (nbits1, acc1, opos1, out1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (nbits, acc, opos, out))

def huffman_decode_into_loop6 (tbl : _root_.huffman.HuffDecodeTables) (nbits : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) (opos : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (nbits, acc, opos, out) => _root_.huffman.huffman_decode_into_loop6.body tbl nbits acc opos out) (nbits, acc, opos, out)

/-- `fn:huffman::huffman_decode_into` -/
def huffman_decode_into (input : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (len : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) (tbl : _root_.huffman.HuffDecodeTables) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) := do
  if len = 0#i32 then
    _root_.Aeneas.Std.Result.ok (0#i32, out)
  else
    let __t_1 ← do
      if ((_root_.Decidable.decide (start < 0#i32)) || (_root_.Decidable.decide (len < 0#i32))) then
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
      else
        let __t ← _root_.Pion.Bytes.length input
        _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (start > __t))
    let __t_3 ← do
      if __t_1 then
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
      else
        let __t_2 ← _root_.Pion.Bytes.length input
        _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (len > (_root_.Pion.I32.sub __t_2 start)))
    let __t_6 ← do
      if __t_3 then
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
      else
        let __t_4 ← _root_.Pion.Bytes.length out
        let __t_5 ← _root_.Pion.I32.div (_root_.Pion.I32.mul len 8#i32) 5#i32
        _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (__t_4 < (_root_.Pion.I32.add __t_5 2#i32)))
    if __t_6 then
      _root_.Aeneas.Std.Result.ok ((-3)#i32, out)
    else
      let «end» := (_root_.Pion.I32.add start len)
      let i := start
      let opos := 0#i32
      let acc := 0#u64
      let nbits := 0#i32
      let __s ← _root_.huffman.huffman_decode_into_loop0 «end» input tbl nbits i acc opos out
      match __s with
      | .inl __r => _root_.Aeneas.Std.Result.ok __r
      | .inr (nbits1, i1, acc1, opos1, out1) =>
        let (nbits2, acc2, opos2, out2) ← _root_.huffman.huffman_decode_into_loop6 tbl nbits1 acc1 opos1 out1
        if nbits2 > 7#i32 then
          _root_.Aeneas.Std.Result.ok ((-2)#i32, out2)
        else
          let __t_63 ← do
            if nbits2 > 0#i32 then
              let __t_61 ← _root_.Pion.U64.shr_i32 acc2 (_root_.Pion.I32.sub 64#i32 nbits2)
              let __t_62 ← _root_.Pion.U64.shl_i32 1#u64 nbits2
              _root_.Aeneas.Std.Result.ok (__t_61 != (_root_.Pion.U64.sub __t_62 1#u64))
            else
              _root_.Aeneas.Std.Result.ok _root_.Bool.false
          if __t_63 then
            _root_.Aeneas.Std.Result.ok ((-2)#i32, out2)
          else
            _root_.Aeneas.Std.Result.ok (opos2, out2)

def huffman_decode_into_fixed_loop1.body («end» : _root_.Aeneas.Std.I32) (input : _root_.Pion.Bytes) (nbits : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64)) := do
  if ((_root_.Decidable.decide (nbits <= 56#i32)) && (_root_.Decidable.decide (i < «end»))) then
    let __t_15 ← _root_.Pion.Bytes.get input i
    let __t_16 ← _root_.Pion.U64.shl_i32 (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.U8.to_int __t_15))) (_root_.Pion.I32.sub 56#i32 nbits)
    let acc1 := (_root_.Pion.U64.bor acc __t_16)
    let nbits1 := (_root_.Pion.I32.add nbits 8#i32)
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (nbits1, i1, acc1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (nbits, i, acc))

def huffman_decode_into_fixed_loop1 («end» : _root_.Aeneas.Std.I32) (input : _root_.Pion.Bytes) (nbits : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64) :=
  _root_.Aeneas.Std.loop (fun (nbits, i, acc) => _root_.huffman.huffman_decode_into_fixed_loop1.body «end» input nbits i acc) (nbits, i, acc)

def huffman_decode_into_fixed_loop2.body (tbl : _root_.huffman.HuffDecodeTables) (nbits : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) (opos : _root_.Aeneas.Std.I32) (out : (_root_.Pion.FixedArray _root_.Aeneas.Std.U8)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.U8)) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.U8))) := do
  if nbits >= 24#i32 then
    let __t_17 ← _root_.Pion.U64.shr acc 52#u64
    let e0 ← _root_.Pion.FixedArray.get tbl.lut12 (_root_.Pion.U64.to_int __t_17)
    if e0 = 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (nbits, acc, opos, out))
    else
      let b0 := (_root_.Pion.I32.band e0 15#i32)
      let __t_19 := opos
      let __t_20 ← _root_.Pion.I32.shr e0 8#i32
      let out1 ← _root_.Pion.FixedArray.set out __t_19 (_root_.Pion.I32.to_byte (_root_.Pion.I32.band __t_20 255#i32))
      let (out2, opos1) ← do
        if (_root_.Pion.I32.band e0 16777216#i32) ≠ 0#i32 then
          let __t_22 := (_root_.Pion.I32.add opos 1#i32)
          let __t_23 ← _root_.Pion.I32.shr e0 16#i32
          let out3 ← _root_.Pion.FixedArray.set out1 __t_22 (_root_.Pion.I32.to_byte (_root_.Pion.I32.band __t_23 255#i32))
          let opos2 := (_root_.Pion.I32.add opos 2#i32)
          _root_.Aeneas.Std.Result.ok (out3, opos2)
        else
          let opos3 := (_root_.Pion.I32.add opos 1#i32)
          _root_.Aeneas.Std.Result.ok (out1, opos3)
      let acc1 ← _root_.Pion.U64.shl_i32 acc b0
      let nbits1 := (_root_.Pion.I32.sub nbits b0)
      let __t_26 ← _root_.Pion.U64.shr acc1 52#u64
      let e1 ← _root_.Pion.FixedArray.get tbl.lut12 (_root_.Pion.U64.to_int __t_26)
      if e1 = 0#i32 then
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (nbits1, acc1, opos1, out2))
      else
        let b1 := (_root_.Pion.I32.band e1 15#i32)
        let __t_28 := opos1
        let __t_29 ← _root_.Pion.I32.shr e1 8#i32
        let out4 ← _root_.Pion.FixedArray.set out2 __t_28 (_root_.Pion.I32.to_byte (_root_.Pion.I32.band __t_29 255#i32))
        let (out5, opos4) ← do
          if (_root_.Pion.I32.band e1 16777216#i32) ≠ 0#i32 then
            let __t_31 := (_root_.Pion.I32.add opos1 1#i32)
            let __t_32 ← _root_.Pion.I32.shr e1 16#i32
            let out6 ← _root_.Pion.FixedArray.set out4 __t_31 (_root_.Pion.I32.to_byte (_root_.Pion.I32.band __t_32 255#i32))
            let opos5 := (_root_.Pion.I32.add opos1 2#i32)
            _root_.Aeneas.Std.Result.ok (out6, opos5)
          else
            let opos6 := (_root_.Pion.I32.add opos1 1#i32)
            _root_.Aeneas.Std.Result.ok (out4, opos6)
        let acc2 ← _root_.Pion.U64.shl_i32 acc1 b1
        let nbits2 := (_root_.Pion.I32.sub nbits1 b1)
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (nbits2, acc2, opos4, out5))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (nbits, acc, opos, out))

def huffman_decode_into_fixed_loop2 (tbl : _root_.huffman.HuffDecodeTables) (nbits : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) (opos : _root_.Aeneas.Std.I32) (out : (_root_.Pion.FixedArray _root_.Aeneas.Std.U8)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.U8)) :=
  _root_.Aeneas.Std.loop (fun (nbits, acc, opos, out) => _root_.huffman.huffman_decode_into_fixed_loop2.body tbl nbits acc opos out) (nbits, acc, opos, out)

def huffman_decode_into_fixed_loop4.body («end» : _root_.Aeneas.Std.I32) (input : _root_.Pion.Bytes) (nbits : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64)) := do
  if ((_root_.Decidable.decide (nbits <= 56#i32)) && (_root_.Decidable.decide (i < «end»))) then
    let __t_44 ← _root_.Pion.Bytes.get input i
    let __t_45 ← _root_.Pion.U64.shl_i32 (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.U8.to_int __t_44))) (_root_.Pion.I32.sub 56#i32 nbits)
    let acc1 := (_root_.Pion.U64.bor acc __t_45)
    let nbits1 := (_root_.Pion.I32.add nbits 8#i32)
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (nbits1, i1, acc1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (nbits, i, acc))

def huffman_decode_into_fixed_loop4 («end» : _root_.Aeneas.Std.I32) (input : _root_.Pion.Bytes) (nbits : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64) :=
  _root_.Aeneas.Std.loop (fun (nbits, i, acc) => _root_.huffman.huffman_decode_into_fixed_loop4.body «end» input nbits i acc) (nbits, i, acc)

def huffman_decode_into_fixed_loop5.body (tbl : _root_.huffman.HuffDecodeTables) (consumed : _root_.Aeneas.Std.I32) (nbits : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) (cur : _root_.Aeneas.Std.I32) (opos : _root_.Aeneas.Std.I32) (out : (_root_.Pion.FixedArray _root_.Aeneas.Std.U8)) (found : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.U8) × _root_.Bool) (_root_.Sum (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.U8)) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.U8) × _root_.Bool))) := do
  if consumed < nbits then
    let __t_46 ← _root_.Pion.U64.shr_i32 acc (_root_.Pion.I32.sub 63#i32 consumed)
    let __t_49 ← do
      if (_root_.Pion.U64.to_int (_root_.Pion.U64.band __t_46 1#u64)) = 0#i32 then
        let __t_47 ← _root_.Pion.FixedArray.get tbl.left cur
        _root_.Aeneas.Std.Result.ok __t_47
      else
        let __t_48 ← _root_.Pion.FixedArray.get tbl.right cur
        _root_.Aeneas.Std.Result.ok __t_48
    let cur1 := __t_49
    let consumed1 := (_root_.Pion.I32.add consumed 1#i32)
    if cur1 < 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl ((-1)#i32, out)))
    else
      let ls ← _root_.Pion.FixedArray.get tbl.leaf_sym cur1
      if ls >= 0#i32 then
        if ls = 256#i32 then
          _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl ((-1)#i32, out)))
        else
          let __t_51 := opos
          let out1 ← _root_.Pion.FixedArray.set out __t_51 (_root_.Pion.I32.to_byte ls)
          let opos1 := (_root_.Pion.I32.add opos 1#i32)
          let acc1 ← _root_.Pion.U64.shl_i32 acc consumed1
          let nbits1 := (_root_.Pion.I32.sub nbits consumed1)
          let found1 := _root_.Bool.true
          _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (consumed1, nbits1, acc1, cur1, opos1, out1, found1)))
      else
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (consumed1, nbits, acc, cur1, opos, out, found))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (consumed, nbits, acc, cur, opos, out, found)))

def huffman_decode_into_fixed_loop5 (tbl : _root_.huffman.HuffDecodeTables) (consumed : _root_.Aeneas.Std.I32) (nbits : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) (cur : _root_.Aeneas.Std.I32) (opos : _root_.Aeneas.Std.I32) (out : (_root_.Pion.FixedArray _root_.Aeneas.Std.U8)) (found : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.U8)) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.U8) × _root_.Bool)) :=
  _root_.Aeneas.Std.loop (fun (consumed, nbits, acc, cur, opos, out, found) => _root_.huffman.huffman_decode_into_fixed_loop5.body tbl consumed nbits acc cur opos out found) (consumed, nbits, acc, cur, opos, out, found)

def huffman_decode_into_fixed_loop3.body (tbl : _root_.huffman.HuffDecodeTables) («end» : _root_.Aeneas.Std.I32) (input : _root_.Pion.Bytes) (nbits : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) (opos : _root_.Aeneas.Std.I32) (out : (_root_.Pion.FixedArray _root_.Aeneas.Std.U8)) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.U8) × _root_.Aeneas.Std.I32) (_root_.Sum (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.U8)) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.U8) × _root_.Aeneas.Std.I32))) := do
  if nbits >= 12#i32 then
    let __t_35 ← _root_.Pion.U64.shr acc 52#u64
    let e ← _root_.Pion.FixedArray.get tbl.lut12 (_root_.Pion.U64.to_int __t_35)
    if e ≠ 0#i32 then
      let bits := (_root_.Pion.I32.band e 15#i32)
      let __t_37 := opos
      let __t_38 ← _root_.Pion.I32.shr e 8#i32
      let out1 ← _root_.Pion.FixedArray.set out __t_37 (_root_.Pion.I32.to_byte (_root_.Pion.I32.band __t_38 255#i32))
      let (out2, opos1) ← do
        if (_root_.Pion.I32.band e 16777216#i32) ≠ 0#i32 then
          let __t_40 := (_root_.Pion.I32.add opos 1#i32)
          let __t_41 ← _root_.Pion.I32.shr e 16#i32
          let out3 ← _root_.Pion.FixedArray.set out1 __t_40 (_root_.Pion.I32.to_byte (_root_.Pion.I32.band __t_41 255#i32))
          let opos2 := (_root_.Pion.I32.add opos 2#i32)
          _root_.Aeneas.Std.Result.ok (out3, opos2)
        else
          let opos3 := (_root_.Pion.I32.add opos 1#i32)
          _root_.Aeneas.Std.Result.ok (out1, opos3)
      let acc1 ← _root_.Pion.U64.shl_i32 acc bits
      let nbits1 := (_root_.Pion.I32.sub nbits bits)
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (nbits1, acc1, opos1, out2, i))
    else
      let (nbits2, i1, acc2) ← _root_.huffman.huffman_decode_into_fixed_loop4 «end» input nbits i acc
      let cur := 0#i32
      let consumed := 0#i32
      let found := _root_.Bool.false
      let __s ← _root_.huffman.huffman_decode_into_fixed_loop5 tbl consumed nbits2 acc2 cur opos out found
      match __s with
      | .inl __r => _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl __r))
      | .inr (consumed1, nbits3, acc3, cur1, opos4, out4, found1) =>
        if (!found1) then
          _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl ((-2)#i32, out4)))
        else
          _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (nbits3, acc3, opos4, out4, i1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (nbits, acc, opos, out, i)))

def huffman_decode_into_fixed_loop3 (tbl : _root_.huffman.HuffDecodeTables) («end» : _root_.Aeneas.Std.I32) (input : _root_.Pion.Bytes) (nbits : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) (opos : _root_.Aeneas.Std.I32) (out : (_root_.Pion.FixedArray _root_.Aeneas.Std.U8)) (i : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.U8)) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.U8) × _root_.Aeneas.Std.I32)) :=
  _root_.Aeneas.Std.loop (fun (nbits, acc, opos, out, i) => _root_.huffman.huffman_decode_into_fixed_loop3.body tbl «end» input nbits acc opos out i) (nbits, acc, opos, out, i)

def huffman_decode_into_fixed_loop0.body («end» : _root_.Aeneas.Std.I32) (input : _root_.Pion.Bytes) (tbl : _root_.huffman.HuffDecodeTables) (nbits : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) (opos : _root_.Aeneas.Std.I32) (out : (_root_.Pion.FixedArray _root_.Aeneas.Std.U8)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.U8)) (_root_.Sum (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.U8)) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.U8)))) := do
  if _root_.Bool.true then
    let (acc1, nbits1, i1) ← do
      if ((_root_.Decidable.decide (nbits <= 32#i32)) && (_root_.Decidable.decide ((_root_.Pion.I32.add i 4#i32) <= «end»))) then
        let __t_7 ← _root_.Pion.Bytes.get input i
        let __t_8 ← _root_.Pion.I32.shl (_root_.Pion.U8.to_int __t_7) 24#i32
        let __t_9 ← _root_.Pion.Bytes.get input (_root_.Pion.I32.add i 1#i32)
        let __t_10 ← _root_.Pion.I32.shl (_root_.Pion.U8.to_int __t_9) 16#i32
        let __t_11 ← _root_.Pion.Bytes.get input (_root_.Pion.I32.add i 2#i32)
        let __t_12 ← _root_.Pion.I32.shl (_root_.Pion.U8.to_int __t_11) 8#i32
        let __t_13 ← _root_.Pion.Bytes.get input (_root_.Pion.I32.add i 3#i32)
        let w := (_root_.Pion.U64.band (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 (_root_.Pion.I32.bor (_root_.Pion.I32.bor (_root_.Pion.I32.bor __t_8 __t_10) __t_12) (_root_.Pion.U8.to_int __t_13)))) 4294967295#u64)
        let __t_14 ← _root_.Pion.U64.shl_i32 w (_root_.Pion.I32.sub 32#i32 nbits)
        let acc2 := (_root_.Pion.U64.bor acc __t_14)
        let nbits2 := (_root_.Pion.I32.add nbits 32#i32)
        let i2 := (_root_.Pion.I32.add i 4#i32)
        _root_.Aeneas.Std.Result.ok (acc2, nbits2, i2)
      else
        _root_.Aeneas.Std.Result.ok (acc, nbits, i)
    let (nbits3, i3, acc3) ← _root_.huffman.huffman_decode_into_fixed_loop1 «end» input nbits1 i1 acc1
    if nbits3 < 12#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (nbits3, i3, acc3, opos, out)))
    else
      let (nbits4, acc4, opos1, out1) ← _root_.huffman.huffman_decode_into_fixed_loop2 tbl nbits3 acc3 opos out
      let __s ← _root_.huffman.huffman_decode_into_fixed_loop3 tbl «end» input nbits4 acc4 opos1 out1 i3
      match __s with
      | .inl __r => _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inl __r))
      | .inr (nbits5, acc5, opos2, out2, i4) =>
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (nbits5, i4, acc5, opos2, out2))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (.inr (nbits, i, acc, opos, out)))

def huffman_decode_into_fixed_loop0 («end» : _root_.Aeneas.Std.I32) (input : _root_.Pion.Bytes) (tbl : _root_.huffman.HuffDecodeTables) (nbits : _root_.Aeneas.Std.I32) (i : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) (opos : _root_.Aeneas.Std.I32) (out : (_root_.Pion.FixedArray _root_.Aeneas.Std.U8)) :
    _root_.Aeneas.Std.Result (_root_.Sum (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.U8)) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.U8))) :=
  _root_.Aeneas.Std.loop (fun (nbits, i, acc, opos, out) => _root_.huffman.huffman_decode_into_fixed_loop0.body «end» input tbl nbits i acc opos out) (nbits, i, acc, opos, out)

def huffman_decode_into_fixed_loop6.body (tbl : _root_.huffman.HuffDecodeTables) (nbits : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) (opos : _root_.Aeneas.Std.I32) (out : (_root_.Pion.FixedArray _root_.Aeneas.Std.U8)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.U8)) (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.U8))) := do
  if nbits >= 5#i32 then
    let __t_54 ← _root_.Pion.U64.shr acc 52#u64
    let e_1 ← _root_.Pion.FixedArray.get tbl.lut12 (_root_.Pion.U64.to_int __t_54)
    if e_1 = 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (nbits, acc, opos, out))
    else
      let __t_56 ← _root_.Pion.I32.shr e_1 4#i32
      let l1 := (_root_.Pion.I32.band __t_56 15#i32)
      if l1 > nbits then
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (nbits, acc, opos, out))
      else
        let __t_57 := opos
        let __t_58 ← _root_.Pion.I32.shr e_1 8#i32
        let out1 ← _root_.Pion.FixedArray.set out __t_57 (_root_.Pion.I32.to_byte (_root_.Pion.I32.band __t_58 255#i32))
        let opos1 := (_root_.Pion.I32.add opos 1#i32)
        let acc1 ← _root_.Pion.U64.shl_i32 acc l1
        let nbits1 := (_root_.Pion.I32.sub nbits l1)
        _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (nbits1, acc1, opos1, out1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (nbits, acc, opos, out))

def huffman_decode_into_fixed_loop6 (tbl : _root_.huffman.HuffDecodeTables) (nbits : _root_.Aeneas.Std.I32) (acc : _root_.Aeneas.Std.U64) (opos : _root_.Aeneas.Std.I32) (out : (_root_.Pion.FixedArray _root_.Aeneas.Std.U8)) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Aeneas.Std.U64 × _root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.U8)) :=
  _root_.Aeneas.Std.loop (fun (nbits, acc, opos, out) => _root_.huffman.huffman_decode_into_fixed_loop6.body tbl nbits acc opos out) (nbits, acc, opos, out)

/-- `fn:huffman::huffman_decode_into_fixed` -/
def huffman_decode_into_fixed (input : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (len : _root_.Aeneas.Std.I32) (out : (_root_.Pion.FixedArray _root_.Aeneas.Std.U8)) (tbl : _root_.huffman.HuffDecodeTables) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × (_root_.Pion.FixedArray _root_.Aeneas.Std.U8)) := do
  if len = 0#i32 then
    _root_.Aeneas.Std.Result.ok (0#i32, out)
  else
    let __t_1 ← do
      if ((_root_.Decidable.decide (start < 0#i32)) || (_root_.Decidable.decide (len < 0#i32))) then
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
      else
        let __t ← _root_.Pion.Bytes.length input
        _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (start > __t))
    let __t_3 ← do
      if __t_1 then
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
      else
        let __t_2 ← _root_.Pion.Bytes.length input
        _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (len > (_root_.Pion.I32.sub __t_2 start)))
    let __t_6 ← do
      if __t_3 then
        _root_.Aeneas.Std.Result.ok _root_.Bool.true
      else
        let __t_4 ← _root_.Pion.FixedArray.length out
        let __t_5 ← _root_.Pion.I32.div (_root_.Pion.I32.mul len 8#i32) 5#i32
        _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (__t_4 < (_root_.Pion.I32.add __t_5 2#i32)))
    if __t_6 then
      _root_.Aeneas.Std.Result.ok ((-3)#i32, out)
    else
      let «end» := (_root_.Pion.I32.add start len)
      let i := start
      let opos := 0#i32
      let acc := 0#u64
      let nbits := 0#i32
      let __s ← _root_.huffman.huffman_decode_into_fixed_loop0 «end» input tbl nbits i acc opos out
      match __s with
      | .inl __r => _root_.Aeneas.Std.Result.ok __r
      | .inr (nbits1, i1, acc1, opos1, out1) =>
        let (nbits2, acc2, opos2, out2) ← _root_.huffman.huffman_decode_into_fixed_loop6 tbl nbits1 acc1 opos1 out1
        if nbits2 > 7#i32 then
          _root_.Aeneas.Std.Result.ok ((-2)#i32, out2)
        else
          let __t_63 ← do
            if nbits2 > 0#i32 then
              let __t_61 ← _root_.Pion.U64.shr_i32 acc2 (_root_.Pion.I32.sub 64#i32 nbits2)
              let __t_62 ← _root_.Pion.U64.shl_i32 1#u64 nbits2
              _root_.Aeneas.Std.Result.ok (__t_61 != (_root_.Pion.U64.sub __t_62 1#u64))
            else
              _root_.Aeneas.Std.Result.ok _root_.Bool.false
          if __t_63 then
            _root_.Aeneas.Std.Result.ok ((-2)#i32, out2)
          else
            _root_.Aeneas.Std.Result.ok (opos2, out2)

def huffman_decode_slice_with_loop0.body (r : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (res : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes)) := do
  if i < r then
    let __t_7 := i
    let __t_8 ← _root_.Pion.Bytes.get out i
    let res1 ← _root_.Pion.Bytes.set res __t_7 __t_8
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, res1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, res))

def huffman_decode_slice_with_loop0 (r : _root_.Aeneas.Std.I32) (out : _root_.Pion.Bytes) (i : _root_.Aeneas.Std.I32) (res : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.Pion.Bytes) :=
  _root_.Aeneas.Std.loop (fun (i, res) => _root_.huffman.huffman_decode_slice_with_loop0.body r out i res) (i, res)

/-- `fn:huffman::huffman_decode_slice_with` -/
def huffman_decode_slice_with (input : _root_.Pion.Bytes) (start : _root_.Aeneas.Std.I32) (len : _root_.Aeneas.Std.I32) (tbl : _root_.huffman.HuffDecodeTables) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Pion.Bytes _root_.huffman.HuffmanError) := do
  let __t_1 ← do
    if ((_root_.Decidable.decide (start < 0#i32)) || (_root_.Decidable.decide (len < 0#i32))) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t ← _root_.Pion.Bytes.length input
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (start > __t))
  let __t_3 ← do
    if __t_1 then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      let __t_2 ← _root_.Pion.Bytes.length input
      _root_.Aeneas.Std.Result.ok (_root_.Decidable.decide (len > (_root_.Pion.I32.sub __t_2 start)))
  if __t_3 then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.huffman.HuffmanError.InvalidBounds : (_root_.Pion.Res _root_.Pion.Bytes _root_.huffman.HuffmanError))
  else
    if len = 0#i32 then
      _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok (_root_.Pion.Bytes.new 0#i32) : (_root_.Pion.Res _root_.Pion.Bytes _root_.huffman.HuffmanError))
    else
      let __t_4 ← _root_.Pion.I32.div (_root_.Pion.I32.mul len 8#i32) 5#i32
      let out := (_root_.Pion.Bytes.new (_root_.Pion.I32.add __t_4 2#i32))
      let (r, out1) ← _root_.huffman.huffman_decode_into input start len out tbl
      if r = (-1)#i32 then
        _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.huffman.HuffmanError.InvalidCode : (_root_.Pion.Res _root_.Pion.Bytes _root_.huffman.HuffmanError))
      else
        if r = (-2)#i32 then
          _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.huffman.HuffmanError.InvalidPadding : (_root_.Pion.Res _root_.Pion.Bytes _root_.huffman.HuffmanError))
        else
          if r < 0#i32 then
            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Err _root_.huffman.HuffmanError.InvalidBounds : (_root_.Pion.Res _root_.Pion.Bytes _root_.huffman.HuffmanError))
          else
            let res := (_root_.Pion.Bytes.new r)
            let i := 0#i32
            let (i1, res1) ← _root_.huffman.huffman_decode_slice_with_loop0 r out1 i res
            _root_.Aeneas.Std.Result.ok (_root_.Pion.Res.Ok res1 : (_root_.Pion.Res _root_.Pion.Bytes _root_.huffman.HuffmanError))

/-- `fn:huffman::huffman_decode` -/
def huffman_decode (input : _root_.Pion.Bytes) :
    _root_.Aeneas.Std.Result (_root_.Pion.Res _root_.Pion.Bytes _root_.huffman.HuffmanError) := do
  let __t ← _root_.Pion.Bytes.length input
  let __t_1 ← _root_.huffman.HuffDecodeTables.new
  let __t_2 ← _root_.huffman.huffman_decode_slice_with input 0#i32 __t __t_1
  _root_.Aeneas.Std.Result.ok __t_2

end huffman
