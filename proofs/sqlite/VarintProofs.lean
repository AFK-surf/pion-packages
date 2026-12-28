import ProofSupport

open Aeneas Aeneas.Std Result ControlFlow
open sqlite_verify_core

namespace SqliteProofs

private def upper (v : U64) (s : Nat) : U64 := ⟨v.bv >>> s⟩
private def group (v : U64) (s : Nat) : BitVec 7 := (v.bv >>> s).setWidth 7
private def byte (v : U64) (s : Nat) (more : Bool) : U8 :=
  ⟨(BitVec.ofBool more) ++ group v s⟩
private def lastNine (v : U64) : U8 := ⟨v.bv.setWidth 8⟩

private theorem upper_val (v : U64) (s : Nat) : (upper v s).val = v.val / 2 ^ s := by
  change (v.bv >>> s).toNat = _
  rw [BitVec.toNat_ushiftRight, Nat.shiftRight_eq_div_pow]
  rfl

private theorem upper_upper (v : U64) (s t : Nat) : upper (upper v s) t = upper v (s + t) := by
  apply UScalar.eq_of_val_eq
  rw [upper_val, upper_val, upper_val, Nat.div_div_eq_div_mul, Nat.pow_add]

private theorem upper_zero (v : U64) : upper v 0 = v := by
  apply UScalar.eq_of_val_eq
  simp [upper_val]

private theorem shr7 (v : U64) : Pion.U64.shr v 7#u64 = ok (upper v 7) := rfl

private theorem shrIndex (v : U64) (i : I32) (s : Nat) (hi : i.val = s) (hs : s < 64) :
    Pion.U64.shr_i32 v i = ok (upper v s) := by
  simp [Pion.U64.shr_i32_if, hi, hs, upper]

private theorem pack_more (v : U64) (s : Nat) :
    Pion.I32.to_byte (Pion.I32.bor (Pion.I32.band (Pion.U64.to_int (upper v s)) 127#i32) 128#i32) =
      byte v s true := by
  apply UScalar.eq_of_val_eq
  change (Pion.I32.to_byte _).bv.toNat = ((BitVec.ofBool true) ++ group v s).toNat
  congr 1
  simp only [Pion.I32.to_byte, Pion.I32.bor, Pion.I32.band, Pion.U64.to_int,
    IScalar.hcast_bv_eq, UScalar.hcast_bv_eq]
  change ((((v.bv >>> s).setWidth 32 &&& 127#32) ||| 128#32).signExtend 8) = _
  apply BitVec.eq_of_getLsbD_eq
  intro i hi
  simp only [BitVec.getLsbD_signExtend, BitVec.getLsbD_append, group, BitVec.getLsbD_setWidth,
    BitVec.getLsbD_and, BitVec.getLsbD_or, BitVec.getLsbD_ofNat,
    show (127 : Nat) = 2^7 - 1 by decide, show (128 : Nat) = 2^7 by decide,
    Nat.testBit_two_pow_sub_one, Nat.testBit_two_pow]
  by_cases h : i < 7 <;> simp [h, hi, show i < 32 by omega] <;> grind

private theorem pack_last (v : U64) :
    Pion.I32.to_byte (Pion.I32.band (Pion.U64.to_int v) 127#i32) = byte v 0 false := by
  apply UScalar.eq_of_val_eq
  change (Pion.I32.to_byte _).bv.toNat = ((BitVec.ofBool false) ++ group v 0).toNat
  congr 1
  simp only [Pion.I32.to_byte, Pion.I32.band, Pion.U64.to_int, IScalar.hcast_bv_eq, UScalar.hcast_bv_eq]
  change ((v.bv.setWidth 32 &&& 127#32).signExtend 8) = _
  apply BitVec.eq_of_getLsbD_eq
  intro i hi
  simp only [BitVec.getLsbD_signExtend, BitVec.getLsbD_append, group, BitVec.getLsbD_setWidth,
    BitVec.getLsbD_and, BitVec.getLsbD_ofNat, show (127 : Nat) = 2^7 - 1 by decide,
    Nat.testBit_two_pow_sub_one]
  by_cases h : i < 7 <;> simp [h, hi, show i < 32 by omega]

private theorem pack_nine (v : U64) : Pion.I32.to_byte (Pion.U64.to_int v) = lastNine v := by
  apply UScalar.eq_of_val_eq
  change (Pion.I32.to_byte _).bv.toNat = (v.bv.setWidth 8).toNat
  congr 1
  simp only [Pion.I32.to_byte, Pion.U64.to_int, IScalar.hcast_bv_eq, UScalar.hcast_bv_eq]
  change (v.bv.setWidth 32).signExtend 8 = _
  apply BitVec.eq_of_getLsbD_eq
  intro i hi
  simp [BitVec.getLsbD_signExtend, show i < 32 by omega]

private theorem more_bit (v : U64) (s : Nat) (more : Bool) :
    (Pion.U8.to_int (byte v s more) < 128#i32) ↔ more = false := by
  change (Pion.U8.to_int _).val < 128 ↔ _
  rw [byte_value]
  change (((BitVec.ofBool more ++ group v s).toNat : Nat) : Int) < 128 ↔ _
  have hm : (BitVec.ofBool more ++ group v s).msb = more := by
    rw [BitVec.msb_append]
    simp only [Nat.one_ne_zero, ite_false]
    cases more <;> rfl
  rw [BitVec.msb_eq_decide] at hm
  change decide (128 ≤ (BitVec.ofBool more ++ group v s).toNat) = more at hm
  cases more <;> simp_all

private theorem unpack (b : U8) :
    (Pion.I64.to_uint64 (Pion.I32.to_int64 (Pion.I32.band (Pion.U8.to_int b) 127#i32))).bv =
      (b.bv.setWidth 7).setWidth 64 := by
  simp only [Pion.I64.to_uint64, Pion.I32.to_int64, Pion.I32.band, Pion.U8.to_int,
    IScalar.hcast_bv_eq, IScalar.cast_bv_eq, UScalar.hcast_bv_eq]
  change (((b.bv.setWidth 32 &&& 127#32).signExtend 64).signExtend 64) = _
  apply BitVec.eq_of_getLsbD_eq
  intro i hi
  simp only [BitVec.getLsbD_signExtend, BitVec.getLsbD_setWidth, BitVec.getLsbD_and,
    BitVec.getLsbD_ofNat, show (127 : Nat) = 2^7 - 1 by decide, Nat.testBit_two_pow_sub_one]
  by_cases h : i < 32 <;> by_cases h7 : i < 7 <;> by_cases h8 : i < 8 <;>
    simp_all [BitVec.msb_eq_getLsbD_last, Bool.and_comm]
  all_goals omega

private theorem unpack_last (b : U8) :
    (Pion.I64.to_uint64 (Pion.I32.to_int64 (Pion.U8.to_int b))).bv = b.bv.setWidth 64 := by
  simp only [Pion.I64.to_uint64, Pion.I32.to_int64, Pion.U8.to_int,
    IScalar.hcast_bv_eq, IScalar.cast_bv_eq, UScalar.hcast_bv_eq]
  change ((b.bv.setWidth 32).signExtend 64).signExtend 64 = _
  apply BitVec.eq_of_getLsbD_eq
  intro i hi
  simp only [BitVec.getLsbD_signExtend, BitVec.getLsbD_setWidth]
  by_cases h : i < 32 <;> by_cases h8 : i < 8 <;>
    simp_all [BitVec.msb_eq_getLsbD_last]
  all_goals omega

private theorem group_byte (v : U64) (s : Nat) (more : Bool) :
    (byte v s more).bv.setWidth 7 = group v s := by
  apply BitVec.eq_of_getLsbD_eq
  intro i hi
  change ((BitVec.ofBool more ++ group v s).setWidth 7).getLsbD i = _
  rw [BitVec.getLsbD_setWidth, BitVec.getLsbD_append]
  simp [hi]

/-- Consuming one seven-bit group recovers the next prefix of the original value. -/
private theorem append_group (v : U64) (s : Nat) (more : Bool) :
    Pion.U64.bor ⟨(upper v (s + 7)).bv <<< 7⟩
      (Pion.I64.to_uint64 (Pion.I32.to_int64 (Pion.I32.band (Pion.U8.to_int (byte v s more)) 127#i32))) =
      upper v s := by
  apply UScalar.eq_of_val_eq
  change (((upper v (s + 7)).bv <<< 7) ||| _).toNat = (upper v s).bv.toNat
  congr 1
  rw [unpack, group_byte]
  apply BitVec.eq_of_getLsbD_eq
  intro i hi
  simp only [upper, group, BitVec.getLsbD_or, BitVec.getLsbD_shiftLeft,
    BitVec.getLsbD_ushiftRight, BitVec.getLsbD_setWidth]
  by_cases h : i < 7 <;> simp [h, hi]
  all_goals grind

private theorem append_last (v : U64) :
    Pion.U64.bor ⟨(upper v 8).bv <<< 8⟩
      (Pion.I64.to_uint64 (Pion.I32.to_int64 (Pion.U8.to_int (lastNine v)))) = v := by
  apply UScalar.eq_of_val_eq
  change (((upper v 8).bv <<< 8) ||| _).toNat = v.bv.toNat
  congr 1
  rw [unpack_last]
  apply BitVec.eq_of_getLsbD_eq
  intro i hi
  simp only [upper, lastNine, BitVec.getLsbD_or, BitVec.getLsbD_shiftLeft,
    BitVec.getLsbD_setWidth]
  by_cases h : i < 8 <;> simp [h, hi]
  all_goals grind

private abbrev idx (n : Nat) : I32 := ⟨BitVec.ofNat 32 n⟩

private theorem idx_val (n : Nat) (hn : n ≤ 2147483647) : (idx n).val = n := by
  change (BitVec.ofNat 32 n).toInt = n
  rw [BitVec.toInt_ofNat']
  exact Int.bmod_eq_of_le (by omega) (by omega)

private theorem idx_succ (n : Nat) : Pion.I32.add (idx n) 1#i32 = idx (n + 1) := by
  apply IScalar.eq_of_val_eq
  change (BitVec.ofNat 32 n + 1#32).toInt = (BitVec.ofNat 32 (n + 1)).toInt
  rw [BitVec.ofNat_add]

private theorem size_get (data : Pion.Bytes) (i : Nat) (hi : i ≤ 2147483647)
    (b : U8) (hb : data.val[i]? = some b) : data.get (idx i) = ok b := by
  have hbound : i < data.val.length := by
    by_contra! h
    simp [List.getElem?_eq_none_iff.mpr h] at hb
  unfold Pion.Bytes.get Pion.listGet
  have hv := idx_val i hi
  have hb' : Pion.inBounds (idx i) data.val.length := by
    unfold Pion.inBounds
    omega
  rw [dite_eq_left hb']
  congr 1
  simpa [hv, List.getElem?_eq_getElem hbound] using hb

private theorem size_set (data : Pion.Bytes) (i : Nat) (hi : i ≤ 2147483647)
    (hb : i < data.val.length) (b : U8) : data.set (idx i) b = ok ⟨data.val.set i b⟩ := by
  unfold Pion.Bytes.set Pion.listSet
  have hv := idx_val i hi
  simp [hv, hb, bind_ok]

private theorem width_loop (v : U64) (hv : v.val < 2 ^ 56) :
    Spec (encode_varint_loop1 v 1#i32)
      (fun r => ∃ w : Nat, 1 ≤ w ∧ w ≤ 8 ∧ r.2 = idx w ∧ upper v (7 * w) = 0#u64) := by
  unfold encode_varint_loop1
  let inv (r : U64 × I32) := ∃ w : Nat, 1 ≤ w ∧ w ≤ 8 ∧ r.2 = idx w ∧ r.1 = upper v (7 * (w - 1))
  refine spec_loop _ inv (fun r => (8 - r.2.val).toNat) _ ?_ _ ?_
  · rintro ⟨rest, width⟩ ⟨w, hlo, hhi, rfl, rfl⟩
    unfold encode_varint_loop1.body
    dsimp only
    have hw := idx_val w (by omega)
    split
    · rename_i h
      change 128 ≤ (upper v (7 * (w - 1))).val at h
      have hw8 : w < 8 := by
        by_contra! h8
        have he : w = 8 := by omega
        subst w
        rw [upper_val, Nat.le_div_iff_mul_le (by decide)] at h
        omega
      rw [shr7, bind_ok, idx_succ]
      refine ⟨_, rfl, ⟨w + 1, by omega, by omega, rfl, ?_⟩, ?_⟩
      · rw [upper_upper, show 7 * (w - 1) + 7 = 7 * (w + 1 - 1) by omega]
      · have hn := idx_val (w + 1) (by omega)
        change (8 - (idx (w + 1)).val).toNat < (8 - (idx w).val).toNat
        omega
    · rename_i h
      change ¬ 128 ≤ (upper v (7 * (w - 1))).val at h
      refine ⟨_, rfl, w, hlo, hhi, rfl, ?_⟩
      rw [← show 7 * (w - 1) + 7 = 7 * w by omega, ← upper_upper]
      apply UScalar.eq_of_val_eq
      rw [upper_val, Nat.div_eq_of_lt (by omega : (upper v (7 * (w - 1))).val < 2 ^ 7)]
      rfl
  · exact ⟨1, by decide, by decide, rfl, (upper_zero v).symm⟩

private def groupShift (n tail i : Nat) : Nat := tail + 7 * (n - (i + 1))

private def Encoded (v : U64) (n tail : Nat) (b : U8) (data : Pion.Bytes) : Prop :=
  data.val.length = n + 1 ∧ data.val[n]? = some b ∧
  ∀ i < n, data.val[i]? = some (byte v (groupShift n tail i) true)

private theorem init_buffer (n : Nat) (hn : n ≤ 8) (b : U8) :
    Spec ((Pion.Bytes.new (idx (n + 1))).set (idx n) b)
      (fun data => data.val.length = n + 1 ∧ data.val[n]? = some b) := by
  have hv := idx_val (n + 1) (by omega)
  have hlen : (Pion.Bytes.new (idx (n + 1))).val.length = n + 1 := by
    simp [Pion.Bytes.new, Pion.listMake, hv]
  rw [size_set _ _ (by omega) (by omega)]
  exact ⟨_, rfl, by rw [List.length_set, hlen], List.getElem?_set_self (by omega)⟩

private theorem write_groups (v : U64) (n tail : Nat) (hn : n ≤ 8) (b : U8)
    (body : I32 → Pion.Bytes → Result (ControlFlow (I32 × Pion.Bytes) (I32 × Pion.Bytes)))
    (hbody : ∀ i ≤ n, ∀ data : Pion.Bytes, data.val.length = n + 1 →
      body (idx i) data = if i < n then
        ok (.cont (idx (i + 1), ⟨data.val.set i (byte v (groupShift n tail i) true)⟩))
      else ok (.done (idx i, data)))
    (data : Pion.Bytes) (hlen : data.val.length = n + 1) (hb : data.val[n]? = some b) :
    Spec (loop (fun (i, d) => body i d) (0#i32, data)) (fun r => Encoded v n tail b r.2) := by
  let inv (r : I32 × Pion.Bytes) := ∃ i : Nat, i ≤ n ∧ r.1 = idx i ∧ r.2.val.length = n + 1 ∧
    r.2.val[n]? = some b ∧ ∀ j < i, r.2.val[j]? = some (byte v (groupShift n tail j) true)
  refine spec_loop _ inv (fun r => (n - r.1.val.toNat)) _ ?_ _ ?_
  · rintro ⟨_, data⟩ ⟨i, hi, rfl, hl, ht, hp⟩
    dsimp only
    rw [hbody i hi data hl]
    split
    · rename_i him
      have hv := idx_val i (by omega)
      have hv' := idx_val (i + 1) (by omega)
      refine ⟨_, rfl, ⟨i + 1, by omega, rfl, by simpa, ?_, ?_⟩, ?_⟩
      · rw [List.getElem?_set_ne (by omega), ht]
      · intro j hj
        change data.val.length = n + 1 at hl
        by_cases he : i = j
        · subst j
          exact List.getElem?_set_self (by omega)
        · rw [List.getElem?_set_ne he, hp j (by omega)]
      · change n - (idx (i + 1)).val.toNat < n - (idx i).val.toNat
        omega
    · have : i = n := by omega
      subst i
      exact ⟨_, rfl, hl, ht, hp⟩
  · exact ⟨0, Nat.zero_le _, rfl, hlen, hb, fun j hj => (Nat.not_lt_zero j hj).elim⟩

private theorem long_groups (v : U64) (data : Pion.Bytes) (hlen : data.val.length = 9)
    (hb : data.val[8]? = some (lastNine v)) :
    Spec (encode_varint_loop0 v 0#i32 data) (fun r => Encoded v 8 8 (lastNine v) r.2) := by
  unfold encode_varint_loop0
  apply write_groups v 8 8 (by decide) _ _ _ data hlen hb
  intro i hi d hd
  have hv := idx_val i (by omega)
  have h57 : (57#i32 : I32).val = 57 := rfl
  have h7 : (7#i32 : I32).val = 7 := rfl
  have hm := i32_mul 7#i32 (idx i) (by rw [h7, hv]; omega) (by rw [h7, hv]; omega)
  rw [h7, hv] at hm
  unfold encode_varint_loop0.body
  by_cases h : i < 8
  · have hs : (Pion.I32.sub 57#i32 (Pion.I32.mul 7#i32 (idx i))).val = groupShift 8 8 i := by
      rw [i32_sub _ _ (by omega) (by omega), hm, h57, groupShift]
      omega
    have hg : groupShift 8 8 i < 64 := by unfold groupShift; omega
    have hlt : idx i < 8#i32 := by change (idx i).val < 8; omega
    simp only [hlt, h, ite_true, shrIndex v _ _ hs hg, bind_ok, pack_more, idx_succ,
      size_set d i (by omega) (by omega)]
  · have hlt : ¬ idx i < 8#i32 := by change ¬ (idx i).val < 8; omega
    simp [h, hlt]

private theorem short_groups (v : U64) (n : Nat) (hn : n ≤ 7) (data : Pion.Bytes)
    (hlen : data.val.length = n + 1) (hb : data.val[n]? = some (byte v 0 false)) :
    Spec (encode_varint_loop2 (idx n) (idx (n + 1)) v 0#i32 data)
      (fun r => Encoded v n 7 (byte v 0 false) r.2) := by
  unfold encode_varint_loop2
  apply write_groups v n 7 (by omega) _ _ _ data hlen hb
  intro i hi d hd
  have hv := idx_val i (by omega)
  have hw := idx_val (n + 1) (by omega)
  have hn' := idx_val n (by omega)
  have h7 : (7#i32 : I32).val = 7 := rfl
  have h1 : (1#i32 : I32).val = 1 := rfl
  have sub : Pion.I32.sub (idx (n + 1)) 1#i32 = idx n := by
    apply IScalar.eq_of_val_eq
    rw [i32_sub _ _ (by omega) (by omega)]
    omega
  unfold encode_varint_loop2.body
  by_cases h : i < n
  · have hg : groupShift n 7 i < 64 := by unfold groupShift; omega
    have hlt : idx i < idx n := by change (idx i).val < (idx n).val; omega
    have shift : (Pion.I32.mul 7#i32 (Pion.I32.sub (idx n) (idx i))).val =
        groupShift n 7 i := by
      rw [i32_mul _ _ (by rw [h7, i32_sub _ _ (by omega) (by omega)]; omega)
        (by rw [h7, i32_sub _ _ (by omega) (by omega)]; omega),
        i32_sub _ _ (by omega) (by omega), h7, groupShift]
      omega
    simp only [hlt, h, ite_true, sub, shrIndex v _ _ shift hg, bind_ok, pack_more, idx_succ,
      size_set d i (by omega) (by omega)]
  · have hlt : ¬ idx i < idx n := by change ¬ (idx i).val < (idx n).val; omega
    simp [h, hlt]

private theorem zero_add_idx (i : Nat) : Pion.I32.add 0#i32 (idx i) = idx i := by
  apply IScalar.eq_of_val_eq
  change (0#32 + BitVec.ofNat 32 i).toInt = (BitVec.ofNat 32 i).toInt
  simp

private theorem idx_sub_zero (i : Nat) : Pion.I32.sub (idx i) 0#i32 = idx i := by
  apply IScalar.eq_of_val_eq
  change (BitVec.ofNat 32 i - 0#32).toInt = (BitVec.ofNat 32 i).toInt
  simp

private theorem read_groups (v : U64) (data : Pion.Bytes) (n : Nat) (nine : Bool)
    (hn : n ≤ 8) (hmode : nine = true → n = 8) (hshort : nine = false → n ≤ 7)
    (enc : Encoded v n (if nine then 8 else 7) (if nine then lastNine v else byte v 0 false) data)
    (hzero : upper v ((if nine then 8 else 7) + 7 * n) = 0#u64) :
    read_varint_loop0 (idx (if nine then n else n + 1)) data 0#i32 0#i32 0#u64 = ok
      (if nine then .inr (idx n, upper v 8) else .inl (.Ok (v, idx (n + 1)))) := by
  let tail : Nat := if nine then 8 else 7
  let stop : Nat := if nine then n else n + 1
  let out : Sum (Pion.Res (U64 × I32) SqliteError) (I32 × U64) :=
    if nine then .inr (idx n, upper v 8) else .inl (.Ok (v, idx (n + 1)))
  let inv (s : I32 × U64) := ∃ i : Nat, i ≤ n ∧ s.1 = idx i ∧ s.2 = upper v (tail + 7 * (n - i))
  have hstop : stop ≤ 8 := by
    cases nine <;> simp_all [stop]
    all_goals omega
  have ht := idx_val stop (by omega)
  unfold read_varint_loop0
  change loop _ _ = ok out
  suffices h : Spec (loop (fun (i, a) => read_varint_loop0.body (idx stop) data 0#i32 i a) (0#i32, 0#u64)) (· = out) by
    obtain ⟨r, hr, rfl⟩ := h
    exact hr
  refine spec_loop _ inv (fun s => n - s.1.val.toNat) (· = out) ?_ _ ?_
  · rintro ⟨_, _⟩ ⟨i, hi, rfl, rfl⟩
    change Spec (read_varint_loop0.body (idx stop) data 0#i32 (idx i) _) _
    have hv := idx_val i (by omega)
    by_cases him : i < n
    · have hlt : idx i < idx stop := by
        change (idx i).val < (idx stop).val
        have hns : n ≤ stop := by unfold stop; split <;> omega
        omega
      have hshift : tail + 7 * (n - i) = groupShift n tail i + 7 := by unfold groupShift; omega
      have hnext : tail + 7 * (n - (i + 1)) = groupShift n tail i := rfl
      have hg := size_get data i (by omega) _ (enc.2.2 i him)
      unfold read_varint_loop0.body
      rw [ite_eq_left hlt]
      dsimp only
      rw [zero_add_idx i, hg, bind_ok, hshift]
      have hshl (u : U64) : Pion.U64.shl u 7#u64 = ok ⟨u.bv <<< 7⟩ := rfl
      rw [hshl, bind_ok, ite_eq_right (fun h => by have := (more_bit v _ true).mp h; contradiction), append_group, idx_succ]
      refine ⟨_, rfl, ⟨i + 1, by omega, rfl, by rw [hnext]⟩, ?_⟩
      have hs := idx_val (i + 1) (by omega)
      change n - (idx (i + 1)).val.toNat < n - (idx i).val.toNat
      omega
    · have heq : i = n := by omega
      subst i
      cases nine with
      | true =>
        have hlt : ¬ idx n < idx stop := by simp [stop]
        unfold read_varint_loop0.body
        rw [ite_eq_right hlt]
        exact ⟨_, rfl, by simp [tail, out]⟩
      | false =>
        have hn0 := idx_val n (by omega)
        have hlt : idx n < idx stop := by
          change (idx n).val < (idx stop).val
          have hns : stop = n + 1 := rfl
          omega
        have hg := size_get data n (by omega) (byte v 0 false) enc.2.1
        unfold read_varint_loop0.body
        rw [ite_eq_left hlt]
        dsimp only
        rw [zero_add_idx n, hg, bind_ok]
        have hshl (u : U64) : Pion.U64.shl u 7#u64 = ok ⟨u.bv <<< 7⟩ := rfl
        rw [hshl, bind_ok, ite_eq_left ((more_bit v 0 false).mpr rfl), idx_succ]
        have hTail : tail + 7 * (n - n) = 0 + 7 := by simp [tail]
        rw [hTail, append_group, upper_zero]
        exact ⟨_, rfl, rfl⟩
  · exact ⟨0, Nat.zero_le _, rfl, hzero.symm⟩

private theorem encoded_length (v : U64) (data : Pion.Bytes) (n : Nat) (nine : Bool)
    (hn : n ≤ 8)
    (enc : Encoded v n (if nine then 8 else 7) (if nine then lastNine v else byte v 0 false) data) :
    data.length = ok (idx (n + 1)) := by
  have hv := idx_val (n + 1) (by omega)
  have hb : data.val.length ≤ 2147483647 := by have := enc.1; omega
  unfold Pion.Bytes.length Pion.lengthOf
  rw [dite_eq_left hb]
  congr 1
  apply IScalar.eq_of_val_eq
  simp [hv, enc.1]

private theorem decode_encoded (v : U64) (data : Pion.Bytes) (n : Nat) (nine : Bool)
    (hn : n ≤ 8) (hmode : nine = true → n = 8) (hshort : nine = false → n ≤ 7)
    (enc : Encoded v n (if nine then 8 else 7) (if nine then lastNine v else byte v 0 false) data)
    (hz : upper v ((if nine then 8 else 7) + 7 * n) = 0#u64) :
    (do let stop ← data.length; read_varint data 0#i32 stop) = ok (.Ok (v, idx (n + 1))) := by
  have hv := idx_val (n + 1) (by omega)
  have hlen := encoded_length v data n nine hn enc
  have hnlen : ¬ (0#i32 : I32) ≥ idx (n + 1) := by change ¬ (idx (n + 1)).val ≤ 0; omega
  have hzlen : ¬ (0#i32 : I32) < 0#i32 := by decide
  have hg := read_groups v data n nine hn hmode hshort enc hz
  have hstop : (if idx (n + 1) < 8#i32 then idx (n + 1) else 8#i32) =
      idx (if nine then n else n + 1) := by
    cases nine with
    | false =>
      simp only [Bool.false_eq_true, ite_false]
      have hs := hshort rfl
      by_cases h : idx (n + 1) < 8#i32
      · simp [h]
      · change ¬ (idx (n + 1)).val < 8 at h
        have he : n + 1 = 8 := by omega
        rw [he]
        rfl
    | true =>
      rw [hmode rfl]
      rfl
  rw [hlen, bind_ok]
  unfold read_varint
  simp only [hnlen, hzlen, decide_false, Bool.or_self, Bool.false_eq_true, ite_false,
    hlen, bind_ok, lt_irrefl, idx_sub_zero, hstop, hg]
  cases nine with
  | false => rfl
  | true =>
    have he : n = 8 := hmode rfl
    have hb := size_get data n (by omega) (lastNine v) enc.2.1
    subst n
    have hs (u : U64) : Pion.U64.shl u 8#u64 = ok ⟨u.bv <<< 8⟩ := rfl
    have hnine : ¬ (9#i32 : I32) < 9#i32 := by decide
    change (if (9#i32 : I32) < 9#i32 then _ else _) = _
    rw [ite_eq_right hnine]
    have ha : Pion.I32.add 0#i32 8#i32 = 8#i32 := rfl
    have ha9 : Pion.I32.add 0#i32 9#i32 = 9#i32 := rfl
    have hb8 : data.get 8#i32 = ok (lastNine v) := hb
    simp only [hs, bind_ok, ha, ha9, hb8, append_last]
    rfl

/-- A round trip over the entire unsigned 64-bit input domain, with exact width. -/
theorem varint_roundtrip (v : U64) : ∃ (data : Pion.Bytes) (width : I32),
    encode_varint v = ok data ∧ data.length = ok width ∧
    1 ≤ width.val ∧ width.val ≤ 9 ∧
    read_varint data 0#i32 width = ok (.Ok (v, width)) := by
  unfold encode_varint
  split
  · obtain ⟨init, hinit, hsize, hlast⟩ := init_buffer 8 (by decide) (lastNine v)
    obtain ⟨r, hr, henc⟩ := long_groups v init hsize hlast
    have hz : upper v (8 + 7 * 8) = 0#u64 := by
      apply UScalar.eq_of_val_eq
      rw [upper_val]
      change v.val / 18446744073709551616 = 0
      exact Nat.div_eq_of_lt (U64.lt_succ_max v)
    have hlen := encoded_length v r.2 8 true (by decide) henc
    have hv : (idx (8 + 1)).val = 9 := idx_val (8 + 1) (by decide)
    refine ⟨r.2, idx (8 + 1), ?_, hlen, by omega, by omega, ?_⟩
    · change (do
        let init ← (Pion.Bytes.new (idx 9)).set (idx 8) (Pion.I32.to_byte (Pion.U64.to_int v))
        let r ← encode_varint_loop0 v 0#i32 init
        ok r.2) = _
      simp only [pack_nine, hinit, bind_tc_ok, hr]
    · have hd := decode_encoded v r.2 8 true (by decide) (fun _ => rfl) (by decide) henc hz
      simpa only [hlen, bind_ok] using hd
  · rename_i h
    change ¬ 2^56 ≤ v.val at h
    obtain ⟨⟨rest, width⟩, hw, w, hlo, hhi, rfl, hz⟩ := width_loop v (by omega)
    let n := w - 1
    have hn : n ≤ 7 := by omega
    have hnw : n + 1 = w := by omega
    have hv := idx_val w (by omega)
    have h1 : (1#i32 : I32).val = 1 := rfl
    have hsub : Pion.I32.sub (idx w) 1#i32 = idx n := by
      apply IScalar.eq_of_val_eq
      have hn' := idx_val n (by omega)
      rw [i32_sub _ _ (by omega) (by omega), hn']
      omega
    obtain ⟨init, hinit, hsize, hlast⟩ := init_buffer n (by omega) (byte v 0 false)
    obtain ⟨r, hr, henc⟩ := short_groups v n hn init hsize hlast
    have hlen := encoded_length v r.2 n false (by omega) henc
    have hd := decode_encoded v r.2 n false (by omega) (fun h => by cases h) (fun _ => hn) henc
      (by change upper v (7 + 7 * n) = _; rwa [show 7 + 7 * n = 7 * w by omega])
    rw [hlen, bind_ok, hnw] at hd
    rw [hnw] at hinit hr hlen
    refine ⟨r.2, idx w, ?_, hlen, by omega, by omega, hd⟩
    simp only [hw, bind_ok, pack_last]
    change (do
      let init ← (Pion.Bytes.new (idx w)).set (Pion.I32.sub (idx w) 1#i32) (byte v 0 false)
      let r ← encode_varint_loop2 (Pion.I32.sub (idx w) 1#i32) (idx w) v 0#i32 init
      ok r.2) = _
    simp only [hsub, hinit, hr, bind_tc_ok]

end SqliteProofs
