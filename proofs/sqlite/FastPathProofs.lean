import CodecProofs
import VarintProofs

open Aeneas Aeneas.Std Result ControlFlow
open sqlite_verify_core

namespace SqliteProofs

private def payload7 (byte : U8) : U64 :=
  Pion.I64.to_uint64 (Pion.I32.to_int64 (Pion.I32.band (Pion.U8.to_int byte) 127#i32))

private theorem zero_shift_or (x : U64) : Pion.U64.bor 0#u64 x = x := by
  cases x
  simp [Pion.U64.bor]

private theorem first_loop_step (data : Pion.Bytes) (start count : I32) (b : U8)
    (hc : (0#i32 : I32) < count) (hb : data.get start = ok b)
    (hzero : Pion.I32.add start 0#i32 = start) :
    read_varint_loop0 count data start 0#i32 0#u64 =
      if Pion.U8.to_int b < 128#i32 then
        ok (.inl (.Ok (payload7 b, Pion.I32.add start 1#i32)))
      else read_varint_loop0 count data start 1#i32 (payload7 b) := by
  conv_lhs =>
    unfold read_varint_loop0
    rw [loop.eq_1]
  have hshift : Pion.U64.shl 0#u64 7#u64 = ok 0#u64 := by
    simp [Pion.U64.shl_if]
    rfl
  have h01 : Pion.I32.add 0#i32 1#i32 = 1#i32 := by decide
  simp only [read_varint_loop0.body, hc, ite_true, hzero, hb, bind_ok, hshift, zero_shift_or, h01]
  by_cases h : Pion.U8.to_int b < 128#i32
  · simp only [h, ite_true, bind_ok, payload7]
  · simp only [h, ite_false, bind_ok, payload7]
    rfl

private theorem second_loop_short (data : Pion.Bytes) (start count : I32) (value : U64)
    (h : ¬ (1#i32 : I32) < count) :
    read_varint_loop0 count data start 1#i32 value = ok (.inr (1#i32, value)) := by
  unfold read_varint_loop0
  rw [loop.eq_1]
  simp only [read_varint_loop0.body, h, ite_false, bind_ok]

private theorem second_loop_done (data : Pion.Bytes) (start count : I32) (value : U64) (b : U8)
    (h : (1#i32 : I32) < count) (hb : data.get (Pion.I32.add start 1#i32) = ok b)
    (hs : Pion.U8.to_int b < 128#i32) :
    read_varint_loop0 count data start 1#i32 value = ok
      (.inl (.Ok (Pion.U64.bor ⟨value.bv <<< 7⟩ (payload7 b), Pion.I32.add (Pion.I32.add start 1#i32) 1#i32))) := by
  unfold read_varint_loop0
  rw [loop.eq_1]
  have hshift : Pion.U64.shl value 7#u64 = ok ⟨value.bv <<< 7⟩ := by simp [Pion.U64.shl_if]
  simp only [read_varint_loop0.body, h, ite_true, hb, hshift, hs, bind_ok, payload7]

private theorem decode_first_two (data : Pion.Bytes) (start stop : I32)
    (hs : 0 ≤ start.val) (hr : stop.val ≤ data.val.length) (hlt : start.val < stop.val)
    (len : I32) (hdata : data.length = ok len) (hend : ¬ stop > len)
    (hstart : (decide (start < 0#i32) || decide (start ≥ stop)) = false) :
    read_varint_fast data start stop = read_varint data start stop := by
  unfold read_varint_fast
  conv_rhs => unfold read_varint
  simp only [hstart, hdata, hend, Bool.false_eq_true, ite_false, decide_false, bind_ok]
  let width := Pion.I32.sub stop start
  let count := if width < 8#i32 then width else 8#i32
  have hm := i32_max stop
  have hw : width.val = stop.val - start.val := i32_sub _ _ (by omega) (by omega)
  have hc : count.val = min width.val 8 := by
    unfold count
    split
    · rename_i hx
      change width.val < 8 at hx
      simp [min_eq_left (Int.le_of_lt hx)]
    · rename_i hx
      change ¬ width.val < 8 at hx
      change (8 : Int) = _
      omega
  have hzero : Pion.I32.add start 0#i32 = start := by
    apply IScalar.eq_of_val_eq
    simp
  have hfirst : (0#i32 : I32) < count := by change 0 < count.val; omega
  obtain ⟨b, hb, _⟩ := get_exists data start hs (by omega)
  rw [hb, first_loop_step data start count b hfirst hb hzero]
  by_cases small : Pion.U8.to_int b < 128#i32
  · simp only [small, ite_true, bind_ok, payload7]
  simp only [small, ite_false, bind_ok]
  have hnext : (Pion.I32.add start 1#i32).val = start.val + 1 :=
    add_i32 _ _ (by change 0 ≤ start.val + 1; omega) (by change start.val + 1 ≤ _; omega)
  by_cases short : Pion.I32.add start 1#i32 ≥ stop
  · rw [ite_eq_left short]
    change stop.val ≤ (Pion.I32.add start 1#i32).val at short
    have hsecond : ¬ (1#i32 : I32) < count := by change ¬ 1 < count.val; omega
    have hwidth : width < 9#i32 := by change width.val < 9; omega
    rw [second_loop_short data start count _ hsecond]
    simp only [bind_ok, show Pion.I32.sub stop start < 9#i32 from hwidth, ite_true]
  rw [ite_eq_right short]
  change ¬ stop.val ≤ (Pion.I32.add start 1#i32).val at short
  obtain ⟨b₂, hb₂, _⟩ := get_exists data (Pion.I32.add start 1#i32) (by omega) (by omega)
  rw [hb₂, bind_ok]
  by_cases small₂ : Pion.U8.to_int b₂ < 128#i32
  · rw [ite_eq_left small₂]
    have hsecond : (1#i32 : I32) < count := by change 1 < count.val; omega
    rw [second_loop_done data start count _ b₂ hsecond hb₂ small₂]
    simp only [bind_ok, payload7]
    simp [Pion.U64.shl_if]
  · rw [ite_eq_right small₂]
    change (read_varint data start stop >>= pure) = _
    rw [bind_pure]
    conv_lhs =>
      unfold read_varint
      simp only [hstart, hdata, hend, Bool.false_eq_true, ite_false, decide_false, bind_ok]
      rw [first_loop_step data start count b hfirst hb hzero]
      simp only [small, ite_false]

/-- Includes malformed, truncated and out-of-range inputs, as well as the
    extracted runtime's length failure for a buffer too large for Pion. -/
theorem read_varint_fast_eq (data : Pion.Bytes) (start stop : I32) :
    read_varint_fast data start stop = read_varint data start stop := by
  by_cases hg : (decide (start < 0#i32) || decide (start ≥ stop)) = true
  · simp only [read_varint_fast, read_varint, hg, ite_true, bind_ok]
  have hg' : (decide (start < 0#i32) || decide (start ≥ stop)) = false := Bool.eq_false_iff.mpr hg
  simp only [Bool.or_eq_true, decide_eq_true_eq, not_or, not_le, not_lt] at hg
  obtain ⟨hs, hlt⟩ := hg
  change 0 ≤ start.val at hs
  change start.val < stop.val at hlt
  by_cases hsize : data.val.length ≤ 2147483647
  · obtain ⟨len, hlen, hlenv⟩ : Spec data.length (fun n => n.val = data.val.length) := by
      unfold Pion.Bytes.length Pion.lengthOf
      rw [dite_eq_left hsize]
      exact ⟨_, rfl, by simp⟩
    by_cases he : stop > len
    · simp only [read_varint_fast, read_varint, hg', Bool.false_eq_true, ite_false,
        hlen, bind_ok, he, decide_true, ite_true]
    · exact decode_first_two _ _ _ hs (by change ¬ len.val < stop.val at he; omega) hlt len hlen he hg'
  · have hfail : data.length = fail .integerOverflow := by
      unfold Pion.Bytes.length Pion.lengthOf
      rw [dite_eq_right hsize]
    simp only [read_varint_fast, read_varint, hg', Bool.false_eq_true, ite_false, hfail, bind_fail]

theorem decode_small_serial_fast_eq (serial : U64) :
    decode_small_serial_fast serial = serial_length serial := by
  unfold decode_small_serial_fast
  by_cases h : serial ≤ 4#u64
  · rw [ite_eq_left h]
    change serial.val ≤ 4 at h
    have he : serial.val = 0 ∨ serial.val = 1 ∨ serial.val = 2 ∨ serial.val = 3 ∨ serial.val = 4 := by omega
    rcases he with h0 | h1 | h2 | h3 | h4
    · rw [show serial = 0#u64 from UScalar.eq_of_val_eq h0]; rfl
    · rw [show serial = 1#u64 from UScalar.eq_of_val_eq h1]; rfl
    · rw [show serial = 2#u64 from UScalar.eq_of_val_eq h2]; rfl
    · rw [show serial = 3#u64 from UScalar.eq_of_val_eq h3]; rfl
    · rw [show serial = 4#u64 from UScalar.eq_of_val_eq h4]; rfl
  · rw [ite_eq_right h]
    split
    · rename_i he
      simp only [Bool.or_eq_true, beq_iff_eq] at he
      rcases he with rfl | rfl <;> rfl
    · change (serial_length serial >>= pure) = _
      rw [bind_pure]

end SqliteProofs
