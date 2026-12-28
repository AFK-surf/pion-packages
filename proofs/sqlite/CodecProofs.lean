import ProofSupport

open Aeneas Aeneas.Std Result ControlFlow
open sqlite_verify_core

namespace SqliteProofs

theorem checked_span_in_bounds (start limit : I32) (length : U64) (span : LocalSpan)
    (h : checked_span start length limit = ok (.Ok span)) :
    0 ≤ span.start.val ∧ 0 ≤ span.length.val ∧ span.start.val + span.length.val ≤ limit.val := by
  simp only [checked_span, Result.ok.injEq] at h
  split at h
  · contradiction
  · rename_i hc
    simp only [Bool.or_eq_true, decide_eq_true_eq, not_or, not_lt] at hc
    obtain ⟨⟨hs, hsl⟩, hl⟩ := hc
    change 0 ≤ start.val at hs
    change start.val ≤ limit.val at hsl
    have hlimit : limit.val ≤ 2147483647 := by scalar_tac
    have hd := i32_sub limit start (by omega) (by omega)
    have hw := i32_to_u64 (Pion.I32.sub limit start) (by omega)
    change (Pion.I64.to_uint64 (Pion.I32.to_int64 (Pion.I32.sub limit start))).val ≥ length.val at hl
    have hn := u64_to_i32 length (by omega)
    cases h
    change 0 ≤ start.val ∧ 0 ≤ (Pion.U64.to_int length).val ∧
      start.val + (Pion.U64.to_int length).val ≤ limit.val
    omega

private def VarintPost (start stop : I32) (r : Pion.Res (U64 × I32) SqliteError) : Prop :=
  match r with
  | .Ok (_, next) => start.val < next.val ∧ next.val ≤ stop.val ∧ next.val ≤ start.val + 9
  | .Err error => error = .Corrupt

private theorem read_prefix (data : Pion.Bytes) (start stop count : I32)
    (hs : 0 ≤ start.val) (he : stop.val ≤ data.val.length)
    (hc : 0 ≤ count.val) (hc8 : count.val ≤ 8) (hr : start.val + count.val ≤ stop.val) :
    Spec (read_varint_loop0 count data start 0#i32 0#u64)
      (fun r => match r with | .inl out => VarintPost start stop out | .inr _ => True) := by
  unfold read_varint_loop0
  refine spec_loop _ (fun s : I32 × U64 => 0 ≤ s.1.val ∧ s.1.val ≤ count.val)
    (fun s => (count.val - s.1.val).toNat) _ ?_ _ ⟨by decide, hc⟩
  rintro ⟨i, v⟩ ⟨hi0, hi1⟩
  change 0 ≤ i.val at hi0
  change i.val ≤ count.val at hi1
  unfold read_varint_loop0.body
  dsimp only
  by_cases hi : i < count
  · rw [ite_eq_left hi]
    change i.val < count.val at hi
    have hmax := i32_max stop
    have ha := add_i32 start i (by omega) (by omega)
    obtain ⟨byte, hbyte, _⟩ := get_exists data (Pion.I32.add start i) (by omega) (by omega)
    rw [hbyte, bind_ok]
    have hshift : Pion.U64.shl v 7#u64 = ok ⟨v.bv <<< 7⟩ := by
      simp [Pion.U64.shl_if]
    rw [hshift, bind_ok]
    by_cases hb : Pion.U8.to_int byte < 128#i32
    · rw [ite_eq_left hb]
      refine ⟨_, rfl, ?_⟩
      change start.val < (Pion.I32.add (Pion.I32.add start i) 1#i32).val ∧ _ ∧ _
      have h1 : (1#i32 : I32).val = 1 := rfl
      rw [add_i32 _ _ (by omega) (by omega), ha, h1]
      omega
    · rw [ite_eq_right hb]
      refine ⟨_, rfl, ?_⟩
      change (0 ≤ (Pion.I32.add i 1#i32).val ∧ (Pion.I32.add i 1#i32).val ≤ count.val) ∧ _
      have h1 : (1#i32 : I32).val = 1 := rfl
      have hadd := add_i32 i 1#i32 (by omega) (by omega)
      simp only [hadd, h1]
      omega
  · rw [ite_eq_right hi]
    exact ⟨_, rfl, trivial⟩

/-- All representable buffers and input offsets yield a normal domain result. -/
theorem read_varint_terminates (data : Pion.Bytes) (start stop : I32)
    (hsize : data.val.length ≤ 2147483647) :
    Spec (read_varint data start stop) (VarintPost start stop) := by
  unfold read_varint
  by_cases hh : (decide (start < 0#i32) || decide (start ≥ stop)) = true
  · rw [ite_eq_left hh, bind_ok]
    exact ⟨_, rfl, rfl⟩
  · rw [ite_eq_right hh]
    simp only [Bool.or_eq_true, decide_eq_true_eq, not_or, not_le, not_lt] at hh
    obtain ⟨hs, hse⟩ := hh
    change 0 ≤ start.val at hs
    change start.val < stop.val at hse
    have hmax := i32_max stop
    obtain ⟨len, hlen, hlenval⟩ : Spec data.length (fun n => n.val = data.val.length) := by
      unfold Pion.Bytes.length Pion.lengthOf
      rw [dite_eq_left hsize]
      exact ⟨_, rfl, by simp⟩
    rw [hlen, bind_ok, bind_ok]
    by_cases he : stop.val ≤ data.val.length
    · have hcomp : ¬ stop > len := by change ¬ stop.val > len.val; omega
      simp only [hcomp, decide_false, Bool.false_eq_true, ite_false]
      have hd := i32_sub stop start (by omega) (by omega)
      let n := if Pion.I32.sub stop start < 8#i32 then Pion.I32.sub stop start else 8#i32
      have h8 : (8#i32 : I32).val = 8 := rfl
      have h9 : (9#i32 : I32).val = 9 := rfl
      have hn : 0 ≤ n.val ∧ n.val ≤ 8 ∧ start.val + n.val ≤ stop.val := by
        unfold n
        split
        · rename_i hc
          change (Pion.I32.sub stop start).val < (8#i32 : I32).val at hc
          omega
        · rename_i hc
          change ¬ (Pion.I32.sub stop start).val < (8#i32 : I32).val at hc
          omega
      obtain ⟨r, hr, post⟩ := read_prefix data start stop n hs he hn.1 hn.2.1 hn.2.2
      change Spec (do
        let out ← read_varint_loop0 n data start 0#i32 0#u64
        match out with
        | .inl r => ok r
        | .inr (_, v) =>
          if Pion.I32.sub stop start < 9#i32 then ok (.Err .Corrupt)
          else do
            let bits ← Pion.U64.shl v 8#u64
            let byte ← data.get (Pion.I32.add start 8#i32)
            ok (.Ok (Pion.U64.bor bits (Pion.I64.to_uint64 (Pion.I32.to_int64 (Pion.U8.to_int byte))),
                Pion.I32.add start 9#i32))) _
      rw [hr, bind_ok]
      cases r with
      | inl out => exact ⟨_, rfl, post⟩
      | inr pair =>
        obtain ⟨_, v⟩ := pair
        dsimp only
        by_cases h9bytes : Pion.I32.sub stop start < 9#i32
        · rw [ite_eq_left h9bytes]
          exact ⟨_, rfl, rfl⟩
        · rw [ite_eq_right h9bytes]
          change ¬ (Pion.I32.sub stop start).val < (9#i32 : I32).val at h9bytes
          have hshift : Pion.U64.shl v 8#u64 = ok ⟨v.bv <<< 8⟩ := by
            simp [Pion.U64.shl_if]
          have hoff := add_i32 start 8#i32 (by omega) (by omega)
          obtain ⟨byte, hbyte, _⟩ := get_exists data (Pion.I32.add start 8#i32) (by omega) (by omega)
          rw [hshift, bind_ok, hbyte, bind_ok]
          refine ⟨_, rfl, ?_⟩
          change start.val < (Pion.I32.add start 9#i32).val ∧ _ ∧ _
          rw [add_i32 _ _ (by omega) (by omega), h9]
          omega
    · have hcomp : stop > len := by change stop.val > len.val; omega
      simp only [hcomp, decide_true, ite_true]
      exact ⟨_, rfl, rfl⟩

private def SpansBounded (limit : I32) (spans : Pion.Array LocalSpan) : Prop :=
  ∀ span ∈ spans.val, 0 ≤ span.start.val ∧ 0 ≤ span.length.val ∧
    span.start.val + span.length.val ≤ limit.val

private def RecordPost (limit : I32) (r : Pion.Res (Pion.Array LocalSpan) SqliteError) : Prop :=
  match r with
  | .Ok spans => SpansBounded limit spans
  | .Err _ => True

private theorem serial_length_total (serial : U64) : Spec (serial_length serial) (fun _ => True) := by
  unfold serial_length
  dsimp only
  have hn : (2#u64 : U64).val ≠ 0 := by decide
  obtain ⟨q, hq, _⟩ := spec_wp (Pion.U64.div_spec (Pion.U64.sub serial 12#u64) hn)
  rw [hq, bind_ok]
  repeat' first | exact ⟨_, rfl, trivial⟩ | apply spec_ite

private theorem record_loop_bounded (data : Pion.Bytes) (header limit offset body : I32)
    (hsize : data.val.length ≤ 2147483647) (ho : 0 ≤ offset.val) :
    Spec (record_spans_loop0 header data limit offset body (Pion.Array.ofList []))
      (fun r => match r with | .inl out => RecordPost limit out | .inr (_, _, a) => SpansBounded limit a) := by
  unfold record_spans_loop0
  refine spec_loop _ (fun s : I32 × I32 × Pion.Array LocalSpan => 0 ≤ s.1.val ∧ SpansBounded limit s.2.2)
    (fun s => (header.val - s.1.val).toNat) _ ?_ _ ⟨ho, by simp [SpansBounded]⟩
  rintro ⟨i, b, a⟩ ⟨hi0, ha⟩
  change 0 ≤ i.val at hi0
  change SpansBounded limit a at ha
  unfold record_spans_loop0.body
  dsimp only
  by_cases hi : i < header
  · rw [ite_eq_left hi]
    obtain ⟨res, hres, hp⟩ := read_varint_terminates data i header hsize
    rw [hres, bind_ok]
    cases res with
    | Err e => exact ⟨_, rfl, trivial⟩
    | Ok pair =>
      obtain ⟨serial, next⟩ := pair
      change i.val < next.val ∧ next.val ≤ header.val ∧ _ at hp
      obtain ⟨len, hlen, _⟩ := serial_length_total serial
      change Spec (Aeneas.Std.bind (serial_length serial) _) _
      rw [hlen, bind_ok]
      cases len with
      | Err e => exact ⟨_, rfl, trivial⟩
      | Ok len =>
        obtain ⟨res, hres⟩ : ∃ r, checked_span b len limit = ok r := by
          exact ⟨_, rfl⟩
        change Spec (Aeneas.Std.bind (checked_span b len limit) _) _
        rw [hres, bind_ok]
        cases res with
        | Err e => exact ⟨_, rfl, trivial⟩
        | Ok span =>
          refine ⟨_, rfl, ⟨⟨by change 0 ≤ next.val; omega, ?_⟩, ?_⟩⟩
          · intro s hs
            simp only [Pion.Array.push, List.mem_append, List.mem_singleton] at hs
            rcases hs with hs | hEq
            · exact ha _ hs
            · rw [hEq]
              exact checked_span_in_bounds b limit len span hres
          · change (header.val - next.val).toNat < (header.val - i.val).toNat
            omega
  · rw [ite_eq_right hi]
    exact ⟨_, rfl, ha⟩

theorem record_span_in_bounds (data : Pion.Bytes) (hsize : data.val.length ≤ 2147483647) :
    Spec (record_spans data)
      (fun r => match r with
        | .Ok spans => ∀ s ∈ spans.val, 0 ≤ s.start.val ∧ 0 ≤ s.length.val ∧
            s.start.val + s.length.val ≤ data.val.length
        | .Err _ => True) := by
  unfold record_spans
  obtain ⟨len, hlen, hlenval⟩ : Spec data.length (fun n => n.val = data.val.length) := by
    unfold Pion.Bytes.length Pion.lengthOf
    rw [dite_eq_left hsize]
    exact ⟨_, rfl, by simp⟩
  rw [hlen, bind_ok]
  obtain ⟨r, hr, hp⟩ := read_varint_terminates data 0#i32 len hsize
  rw [hr, bind_ok]
  cases r with
  | Err e => exact ⟨_, rfl, trivial⟩
  | Ok pair =>
    obtain ⟨size, first⟩ := pair
    change 0 < first.val ∧ _ at hp
    change Spec (if (decide (size < Pion.I64.to_uint64 (Pion.I32.to_int64 first)) ||
        decide (size > Pion.I64.to_uint64 (Pion.I32.to_int64 len))) = true
      then ok (Pion.Res.Err (T := Pion.Array LocalSpan) SqliteError.Corrupt)
      else do
        let r ← record_spans_loop0 (Pion.U64.to_int size) data len first (Pion.U64.to_int size) (Pion.Array.ofList [])
        match r with
        | .inl out => ok out
        | .inr (_, body, spans) => if body ≠ len then ok (.Err .Corrupt) else ok (.Ok spans)) _
    split
    · exact ⟨_, rfl, trivial⟩
    · obtain ⟨r, hr, hp⟩ := record_loop_bounded data (Pion.U64.to_int size) len first
        (Pion.U64.to_int size) hsize (by omega)
      rw [hr, bind_ok]
      cases r with
      | inl out =>
        cases out with
        | Err e => exact ⟨_, rfl, trivial⟩
        | Ok spans =>
          have hspan : SpansBounded len spans := hp
          exact ⟨_, rfl, by simpa only [SpansBounded, hlenval] using hspan⟩
      | inr state =>
        obtain ⟨_, body, spans⟩ := state
        have hspan : SpansBounded len spans := hp
        change Spec (if body ≠ len then ok (Pion.Res.Err (T := Pion.Array LocalSpan) SqliteError.Corrupt) else ok (.Ok spans)) _
        by_cases h : body ≠ len
        · rw [ite_eq_left h]
          exact ⟨_, rfl, trivial⟩
        · rw [ite_eq_right h]
          exact ⟨_, rfl, by simpa only [SpansBounded, hlenval] using hspan⟩

private theorem one_byte_pack (v : U64) (h : v.val < 128) :
    let byte := Pion.I32.to_byte (Pion.I32.band (Pion.U64.to_int v) 127#i32)
    byte.val = v.val := by
  change (((v.bv.setWidth 32) &&& (127#32 : BitVec 32)).signExtend 8).toNat = v.bv.toNat
  change v.bv.toNat < 128 at h
  rw [BitVec.signExtend_eq_setWidth_of_le _ (by decide), BitVec.toNat_setWidth,
    BitVec.toNat_and, BitVec.toNat_setWidth]
  rw [show (127#32 : BitVec 32).toNat = 2^7 - 1 from rfl, Nat.and_two_pow_sub_one_eq_mod (n := 7)]
  simp only [Nat.reducePow]
  omega

private theorem one_byte_unpack (byte : U8) (h : byte.val < 128) :
    (Pion.U8.to_int byte).val = byte.val ∧
    (Pion.I64.to_uint64 (Pion.I32.to_int64 (Pion.I32.band (Pion.U8.to_int byte) 127#i32))).val = byte.val := by
  have hc : (Pion.U8.to_int byte).val = byte.val := by
    change (byte.bv.setWidth 32).toInt = byte.bv.toNat
    rw [BitVec.toInt_eq_toNat_bmod, BitVec.toNat_setWidth, Nat.mod_eq_of_lt (by omega)]
    apply Int.bmod_eq_of_le <;> omega
  have hm : (Pion.I32.band (Pion.U8.to_int byte) 127#i32).val = byte.val := by
    change ((byte.bv.setWidth 32) &&& (127#32 : BitVec 32)).toInt = byte.bv.toNat
    change byte.bv.toNat < 128 at h
    rw [BitVec.toInt_eq_toNat_bmod, BitVec.toNat_and, BitVec.toNat_setWidth]
    rw [show (127#32 : BitVec 32).toNat = 2^7 - 1 from rfl, Nat.and_two_pow_sub_one_eq_mod (n := 7)]
    simp only [Nat.reducePow]
    rw [Nat.mod_eq_of_lt (show byte.bv.toNat < 4294967296 by omega), Nat.mod_eq_of_lt h]
    exact Int.bmod_eq_of_le (by omega) (by omega)
  have hu := i32_to_u64 (Pion.I32.band (Pion.U8.to_int byte) 127#i32) (by omega)
  exact ⟨hc, by omega⟩

theorem varint_roundtrip_one_byte (v : U64) (h : v.val < 128) :
    (do
      let bytes ← encode_varint v
      read_varint bytes 0#i32 1#i32) = ok (.Ok (v, 1#i32)) := by
  let b := Pion.I32.to_byte (Pion.I32.band (Pion.U64.to_int v) 127#i32)
  have hb : b.val = v.val := one_byte_pack v h
  have hb128 : b.val < 128 := by omega
  have h128 : (128#u64 : U64).val = 128 := rfl
  have hlarge : (72057594037927936#u64 : U64).val = 72057594037927936 := rfl
  have hsmall : ¬ v ≥ 128#u64 := by change ¬v.val ≥ (128#u64 : U64).val; omega
  have hnine : ¬ v ≥ 72057594037927936#u64 := by
    change ¬v.val ≥ (72057594037927936#u64 : U64).val
    omega
  have hwidth : encode_varint_loop1 v 1#i32 = ok (v, 1#i32) := by
    unfold encode_varint_loop1
    rw [loop.eq_1]
    simp only [encode_varint_loop1.body, hsmall, ite_false, bind_ok]
  have hstop : Pion.I32.sub 1#i32 1#i32 = 0#i32 := by decide
  have hset : (Pion.Bytes.new 1#i32).set 0#i32 b = ok ⟨[b]⟩ := by
    simp [Pion.Bytes.new, Pion.Bytes.set, Pion.listMake, Pion.listSet]
  have hwrite : encode_varint_loop2 0#i32 1#i32 v 0#i32 ⟨[b]⟩ = ok (0#i32, ⟨[b]⟩) := by
    unfold encode_varint_loop2
    rw [loop.eq_1]
    have hz : ¬ (0#i32 : I32) < 0#i32 := by decide
    simp only [encode_varint_loop2.body, hz, ite_false, bind_ok]
  have henc : encode_varint v = ok ⟨[b]⟩ := by
    unfold encode_varint
    rw [ite_eq_right hnine]
    change Aeneas.Std.bind (encode_varint_loop1 v 1#i32) _ = _
    rw [hwidth, bind_ok]
    change (do
      let bytes ← (Pion.Bytes.new 1#i32).set (Pion.I32.sub 1#i32 1#i32) b
      let pair ← encode_varint_loop2 (Pion.I32.sub 1#i32 1#i32) 1#i32 v 0#i32 bytes
      ok pair.2) = _
    rw [hstop, hset]
    change Aeneas.Std.bind (ok ⟨[b]⟩ : Result Pion.Bytes) _ = _
    rw [bind_ok]
    change Aeneas.Std.bind (encode_varint_loop2 0#i32 1#i32 v 0#i32 ⟨[b]⟩) _ = _
    rw [hwrite, bind_ok]
  rw [henc, bind_ok]
  have hlen : (Pion.Bytes.mk [b]).length = ok 1#i32 := by rfl
  have hget : (Pion.Bytes.mk [b]).get 0#i32 = ok b := by
    simp [Pion.Bytes.get, Pion.listGet]
  have htest : (decide ((0#i32 : I32) < 0#i32) || decide ((0#i32 : I32) ≥ 1#i32)) = false := by decide
  have hsub : Pion.I32.sub 1#i32 0#i32 = 1#i32 := by decide
  have hidx : Pion.I32.add 0#i32 0#i32 = 0#i32 := by decide
  have hplus : Pion.I32.add 0#i32 1#i32 = 1#i32 := by decide
  have hcount : (1#i32 : I32) < 8#i32 := by decide
  have hlt : (0#i32 : I32) < 1#i32 := by decide
  have hle : ¬ (1#i32 : I32) > 1#i32 := by decide
  have hbyte : Pion.U8.to_int b < 128#i32 := by
    have hv := (one_byte_unpack b hb128).1
    change (Pion.U8.to_int b).val < (128#i32 : I32).val
    rw [hv]
    change (b.val : Int) < 128
    exact_mod_cast hb128
  have hunpack : Pion.I64.to_uint64 (Pion.I32.to_int64 (Pion.I32.band (Pion.U8.to_int b) 127#i32)) = v := by
    have hv := (one_byte_unpack b hb128).2.trans hb
    exact UScalar.eq_of_val_eq hv
  have hz : Pion.U64.shl 0#u64 7#u64 = ok 0#u64 := by rfl
  have hor : Pion.U64.bor 0#u64 v = v := by
    change (⟨(0#64 : BitVec 64) ||| v.bv⟩ : U64) = v
    simp
  unfold read_varint
  simp only [htest, Bool.false_eq_true, ite_false, hlen, bind_ok, hle, decide_false,
    hsub, hcount, ite_true]
  unfold read_varint_loop0
  rw [loop.eq_1]
  simp only [read_varint_loop0.body, hlt, ite_true, hidx, hget, bind_ok, hz, hbyte, hplus, hunpack, hor]

private def roundtripSample (v : U64) : Bool :=
  let result : Result Bool := do
    let bytes ← encode_varint v
    let n ← bytes.length
    let decoded ← read_varint bytes 0#i32 n
    ok (match decoded with | .Ok (r, stop) => r == v && stop == n | .Err _ => false)
  result.reducesTo true

/-- info: true -/
#guard_msgs in
#eval ([0, 127, 128, 16383, 16384, 2097151, 268435456, 34359738368,
    4398046511104, 562949953421312, 72057594037927935, 72057594037927936, 18446744073709551615] : List Nat).all
  (fun n => roundtripSample ⟨BitVec.ofNat 64 n⟩)


end SqliteProofs
