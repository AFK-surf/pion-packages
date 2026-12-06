import Masque.Types
import Masque.Funs

open Aeneas Aeneas.Std Result Pion masque

private def fmtErr : MasqueError → String
  | .Truncated => "Truncated"
  | .Limit => "Limit"
  | .Varint => "Varint"
  | .Datagram => "Datagram"
  | .Address => "Address"
  | .Request => "Request"
  | .Route => "Route"
  | .Uri => "Uri"
  | .Closed => "Closed"

private def fmtBytesRes (r : Result (Pion.Res Pion.Bytes MasqueError)) : String :=
  match r.match with
  | .ok (.Ok b) => s!"Ok:len={b.val.length}"
  | .ok (.Err e) => s!"Err:{fmtErr e}"
  | _ => "TRAP"

private def fmtDgramRes (r : Result (Pion.Res Datagram MasqueError)) : String :=
  match r.match with
  | .ok (.Ok d) => s!"Ok:ctx={d.context.val},len={d.payload.val.length}"
  | .ok (.Err e) => s!"Err:{fmtErr e}"
  | _ => "TRAP"

private def fmtH3DgramRes (r : Result (Pion.Res (Std.U64 × Datagram) MasqueError)) : String :=
  match r.match with
  | .ok (.Ok (q, d)) => s!"Ok:q={q.val},ctx={d.context.val},len={d.payload.val.length}"
  | .ok (.Err e) => s!"Err:{fmtErr e}"
  | _ => "TRAP"

private def checkCapsuleSplit : String :=
  let emptyCaps : List Std.U8 := [1#u8, 0#u8, 3#u8, 0#u8]
  match (CapsuleDecoder.new 16#i32).match with
  | .ok (.Ok dec0) =>
    match (CapsuleDecoder.feed dec0 ⟨emptyCaps⟩).match with
    | .ok (.Ok full, _) =>
      match (CapsuleDecoder.feed dec0 ⟨[1#u8]⟩).match with
      | .ok (.Ok c1, dec1) =>
        match (CapsuleDecoder.feed dec1 ⟨[0#u8, 3#u8, 0#u8]⟩).match with
        | .ok (.Ok c2, _) => s!"split_eq={full.val.length == (c1.val.length + c2.val.length)}"
        | _ => "ERR2"
      | _ => "ERR1"
    | _ => "ERR_FULL"
  | _ => "ERR_NEW"

private def checkCausalCompound : String :=
  let compound : List Std.U8 := [2#u8, 0#u8, 1#u8, 4#u8]
  match (CapsuleDecoder.new 3#i32).match with
  | .ok (.Ok dec) =>
    match (CapsuleDecoder.feed dec ⟨compound⟩).match with
    | .ok (.Err e, dec1) =>
      match (CapsuleDecoder.finish dec1).match with
      | .ok (.Err e2, _) => s!"causal={fmtErr e}/{fmtErr e2}"
      | _ => "ERR_STICKY"
    | .ok (.Ok _, _) => "UNEXPECTED_OK"
    | _ => "TRAP"
  | _ => "ERR_NEW"

private def runAll : List String :=
  let emptyDg := Datagram.mk 0#u64 ⟨[]⟩
  let wire0 := match (encode_udp_datagram emptyDg).match with | .ok (.Ok b) => b | _ => ⟨[]⟩
  [ s!"enc0={fmtBytesRes (encode_udp_datagram emptyDg)}"
  , s!"dec0={fmtDgramRes (decode_udp_datagram wire0)}"
  , s!"ovf_ctx={fmtBytesRes (encode_udp_datagram (Datagram.mk 4611686018427387904#u64 ⟨[]⟩))}"
  , s!"ovf_qid={fmtBytesRes (encode_http3_udp_datagram 1152921504606846976#u64 emptyDg)}"
  , s!"h3_dec={fmtH3DgramRes (decode_http3_udp_datagram ⟨[0#u8, 0#u8]⟩)}"
  , checkCapsuleSplit
  , checkCausalCompound
  ]

private def expected : List String :=
  [ "enc0=Ok:len=1"
  , "dec0=Ok:ctx=0,len=0"
  , "ovf_ctx=Err:Varint"
  , "ovf_qid=Err:Datagram"
  , "h3_dec=Ok:q=0,ctx=0,len=0"
  , "split_eq=true"
  , "causal=Request/Request"
  ]

#eval do
  let got := runAll
  IO.println (String.intercalate "\n" got)
  if got != expected then
    throw (IO.userError s!"EvalDiff mismatch: got={got}, expected={expected}")
