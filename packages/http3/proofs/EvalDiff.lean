import Http3.Types
import Http3.Funs

open Aeneas Aeneas.Std Result Pion http3

private def fmtQuarterRes (r : Result (Pion.Res Std.U64 H3Error)) : String :=
  match r.match with
  | .ok (.Ok v) => s!"Ok:{v.val}"
  | .ok (.Err _) => "Err"
  | _ => "TRAP"

private def fmtCtrlRes (r : Result (Pion.Res Bool H3Error)) : String :=
  match r.match with
  | .ok (.Ok b) => if b then "Ok:true" else "Ok:false"
  | .ok (.Err _) => "Err"
  | _ => "TRAP"

private def fmtFieldRes (r : Result (Pion.Res (Std.I32 × Std.I32) H3Error)) : String :=
  match r.match with
  | .ok (.Ok (s, c)) => s!"Ok:{s.val},{c.val}"
  | .ok (.Err _) => "Err"
  | _ => "TRAP"

private def checkStaticTable : String :=
  match qpack_static_table.match with
  | .ok tbl =>
    let b98 := match (static_index_valid tbl 98#i32).match with | .ok b => b | _ => false
    let b99 := match (static_index_valid tbl 99#i32).match with | .ok b => b | _ => false
    let l0 := match (qpack_static_lookup tbl 0#i32).match with | .ok (some e) => e.name | _ => "none"
    let l99 := match (qpack_static_lookup tbl 99#i32).match with | .ok none => "none" | _ => "some"
    s!"tbl_len={tbl.val.length},v98={b98},v99={b99},l0={l0},l99={l99}"
  | _ => "TRAP"

private def runAll : List String :=
  [ checkStaticTable
  , s!"qid_0={fmtQuarterRes (request_quarter_id 0#u64)}"
  , s!"qid_12={fmtQuarterRes (request_quarter_id 12#u64)}"
  , s!"qid_bad={fmtQuarterRes (request_quarter_id 3#u64)}"
  , s!"sid_3={fmtQuarterRes (stream_id_from_quarter_id 3#u64)}"
  , s!"ctrl_init={fmtCtrlRes (accept_control_frame false frame_settings)}"
  , s!"ctrl_missing={fmtCtrlRes (accept_control_frame false 7#u64)}"
  , s!"ctrl_dup={fmtCtrlRes (accept_control_frame true frame_settings)}"
  , s!"fs_ok={fmtFieldRes (field_section_add_size 0#i32 7#i32 3#i32 65536#i32 0#i32 128#i32)}"
  , s!"fs_ovf={fmtFieldRes (field_section_add_size 65500#i32 5#i32 0#i32 65536#i32 0#i32 128#i32)}"
  ]

#eval IO.println (String.intercalate "\n" runAll)
