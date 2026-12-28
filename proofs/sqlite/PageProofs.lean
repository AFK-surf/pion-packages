import ProofSupport
import Init.Data.Nat.Power2.Bitwise

open Aeneas Aeneas.Std Result ControlFlow
open sqlite_verify_core

namespace SqliteProofs

theorem delete_journal_old_image_before_overwrite
    (state : JournalState) (event : JournalEvent) (next : JournalState)
    (h : next_journal state event = ok (.Ok (next, some .OverwriteDatabase))) :
    state = .SyncingJournal ∧ event = .JournalSynced ∧ next = .WritingDatabase := by
  cases state <;> cases event <;> simp [next_journal] at h ⊢
  exact h.symm

theorem journal_sync_requires_written_image
    (state : JournalState) (event : JournalEvent)
    (h : next_journal state event = ok (.Ok (.SyncingJournal, some .SyncJournal))) :
    state = .RecordingOld ∧ event = .JournalWritten := by
  cases state <;> cases event <;> simp [next_journal] at h ⊢

theorem page_alloc_skips_pending_byte_page (size : I32) (last pending allocated : U32)
    (hp : pending_byte_page size = ok pending)
    (ha : page_alloc size last = ok (.Ok allocated)) : allocated ≠ pending := by
  simp only [page_alloc, page_size_valid, bind_ok] at ha
  split at ha
  · simp only [Result.ok.injEq] at ha
    cases ha
  rw [hp, bind_ok] at ha
  simp only [Result.ok.injEq, Pion.Res.Ok.injEq] at ha
  subst allocated
  split
  · rename_i he
    rw [he]
    intro h
    have hb := congrArg (fun v : U32 => v.bv) h
    change pending.bv + 1 = pending.bv at hb
    have hc := congrArg (· - pending.bv) hb
    simp at hc
  · assumption

private theorem fraction (usable factor : I32) (hu : 480 ≤ usable.val)
    (hu' : usable.val ≤ 65536) (hf : factor.val = 32 ∨ factor.val = 64) :
    Spec (Pion.I32.div (Pion.I32.mul (Pion.I32.sub usable 12#i32) factor) 255#i32)
      (fun q => q.val = (usable.val - 12) * factor.val / 255) := by
  have h12 : (12#i32 : I32).val = 12 := rfl
  have h255 : (255#i32 : I32).val = 255 := rfl
  have hs := i32_sub usable 12#i32 (by omega) (by omega)
  rw [h12] at hs
  have hm := i32_mul (Pion.I32.sub usable 12#i32) factor
    (by rcases hf with hf | hf <;> rw [hs, hf] <;> omega)
    (by rcases hf with hf | hf <;> rw [hs, hf] <;> omega)
  have hp : 0 ≤ (Pion.I32.mul (Pion.I32.sub usable 12#i32) factor).val := by
    rcases hf with hf | hf <;> rw [hm, hs, hf] <;> omega
  obtain ⟨q, hq, hqv⟩ := spec_wp
    (Pion.I32.div_spec (x := Pion.I32.mul (Pion.I32.sub usable 12#i32) factor)
      (y := 255#i32) (by omega) (by omega))
  exact ⟨q, hq, by rwa [Int.tdiv_eq_ediv_of_nonneg hp, hm, hs, h255] at hqv⟩

def maxPayload (u : Int) (tableLeaf : Bool) : Int :=
  if tableLeaf then u - 35 else (u - 12) * 64 / 255 - 23

def minPayload (u : Int) : Int := (u - 12) * 32 / 255 - 23

def payloadSpec (u p : Int) (tableLeaf : Bool) : Int :=
  let x := maxPayload u tableLeaf
  let m := minPayload u
  let k := m + (p - m) % (u - 4)
  if p ≤ x then p else if k ≤ x then k else m

theorem local_payload_matches_spec (usable : I32) (payload : U64) (tableLeaf : Bool)
    (h0 : 480 ≤ usable.val) (h1 : usable.val ≤ 65536) :
    Spec (local_payload usable payload tableLeaf)
      (fun r => ∃ n, r = .Ok n ∧ n.val = payloadSpec usable.val payload.val tableLeaf) := by
  have h480 : (480#i32 : I32).val = 480 := rfl
  have h65536 : (65536#i32 : I32).val = 65536 := rfl
  have h35 : (35#i32 : I32).val = 35 := rfl
  have h4 : (4#i32 : I32).val = 4 := rfl
  have h23 : (23#i32 : I32).val = 23 := rfl
  have h64 : (64#i32 : I32).val = 64 := rfl
  have h32 : (32#i32 : I32).val = 32 := rfl
  have hguards : ¬ (decide (usable < 480#i32) || decide (usable > 65536#i32)) = true := by
    simp only [Bool.or_eq_true, decide_eq_true_eq, not_or, not_lt]
    change (480#i32 : I32).val ≤ usable.val ∧ usable.val ≤ (65536#i32 : I32).val
    omega
  unfold local_payload
  rw [ite_eq_right hguards]
  have max_spec : Spec (if tableLeaf = true then ok (Pion.I32.sub usable 35#i32)
      else do
        let q ← Pion.I32.div (Pion.I32.mul (Pion.I32.sub usable 12#i32) 64#i32) 255#i32
        ok (Pion.I32.sub q 23#i32)) (fun x => x.val = maxPayload usable.val tableLeaf) := by
    cases tableLeaf
    · obtain ⟨q, hq, hv⟩ := fraction usable 64#i32 h0 h1 (Or.inr h64)
      simp only [Bool.false_eq_true, ite_false, hq, bind_ok, maxPayload]
      exact ⟨_, rfl, by dsimp only; rw [i32_sub _ _ (by rw [hv, h64]; omega) (by rw [hv, h64]; omega), hv, h64, h23]⟩
    · simp only [ite_true, maxPayload]
      exact ⟨_, rfl, by dsimp only; rw [i32_sub _ _ (by omega) (by omega), h35]⟩
  obtain ⟨x, hx, hX⟩ := max_spec
  rw [hx, bind_ok]
  have hab : 0 ≤ minPayload usable.val ∧ minPayload usable.val ≤ maxPayload usable.val tableLeaf ∧
      maxPayload usable.val tableLeaf ≤ 65536 := by
    cases tableLeaf <;> simp [minPayload, maxPayload] <;> omega
  let p : Int := payload.val
  let xu := Pion.I64.to_uint64 (Pion.I32.to_int64 x)
  have hxu : (xu.val : Int) = maxPayload usable.val tableLeaf :=
    (i32_to_u64 x (by omega)).trans hX
  by_cases hpx : payload ≤ xu
  · rw [ite_eq_left hpx]
    change payload.val ≤ xu.val at hpx
    have hs : p ≤ maxPayload usable.val tableLeaf := by dsimp only [p]; omega
    have hv := u64_to_i32 payload (by omega)
    refine ⟨_, rfl, _, rfl, ?_⟩
    change _ = payloadSpec usable.val p tableLeaf
    rwa [payloadSpec, ite_eq_left hs]
  · rw [ite_eq_right hpx]
    change ¬ payload.val ≤ xu.val at hpx
    have hps : ¬ p ≤ maxPayload usable.val tableLeaf := by dsimp only [p]; omega
    obtain ⟨q, hq, hqv⟩ := fraction usable 32#i32 h0 h1 (Or.inl h32)
    rw [hq, bind_ok]
    rw [h32] at hqv
    let m := Pion.I32.sub q 23#i32
    let mu := Pion.I64.to_uint64 (Pion.I32.to_int64 m)
    let cap := Pion.I32.sub usable 4#i32
    let capu := Pion.I64.to_uint64 (Pion.I32.to_int64 cap)
    have hm : m.val = minPayload usable.val := by
      dsimp only [m]
      rw [i32_sub _ _ (by omega) (by omega), hqv, h23]
      rfl
    have hmu : (mu.val : Int) = minPayload usable.val := (i32_to_u64 m (by omega)).trans hm
    have hcap : cap.val = usable.val - 4 := by
      dsimp only [cap]
      rw [i32_sub _ _ (by omega) (by omega), h4]
    have hcapu : (capu.val : Int) = usable.val - 4 := (i32_to_u64 cap (by omega)).trans hcap
    have hcapne : capu.val ≠ 0 := by omega
    let rem := Pion.U64.sub payload mu
    have hr : (rem.val : Int) = p - minPayload usable.val := by
      have hle : mu.val ≤ payload.val := by omega
      change ((payload.bv - mu.bv).toNat : Int) = _
      rw [BitVec.toNat_sub_of_le (show mu.bv ≤ payload.bv from hle)]
      change ((payload.val - mu.val : Nat) : Int) = _
      omega
    obtain ⟨r, hrEq, hrv⟩ := spec_wp (Pion.U64.rem_spec rem hcapne)
    change Spec (do
      let r ← Pion.U64.rem rem capu
      let k := Pion.I32.add m (Pion.U64.to_int r)
      ok (Pion.Res.Ok (E := SqliteError) (if k ≤ x then k else m))) _
    rw [hrEq, bind_ok]
    have hrBound : r.val < capu.val := by rw [hrv]; exact Nat.mod_lt _ (by omega)
    have hrMod : (r.val : Int) = (p - minPayload usable.val) % (usable.val - 4) := by
      rw [hrv, Int.natCast_mod, hr, hcapu]
    have hri := u64_to_i32 r (by omega)
    let k := Pion.I32.add m (Pion.U64.to_int r)
    have hk : k.val = minPayload usable.val + (p - minPayload usable.val) % (usable.val - 4) := by
      dsimp only [k]
      rw [add_i32 _ _ (by omega) (by omega), hm, hri, hrMod]
    refine ⟨_, rfl, _, rfl, ?_⟩
    change (if k ≤ x then k else m).val = payloadSpec usable.val p tableLeaf
    unfold payloadSpec
    rw [ite_eq_right hps]
    by_cases h : k ≤ x
    · rw [ite_eq_left h, ite_eq_left (by rw [← hk, ← hX]; exact h), hk]
    · rw [ite_eq_right h, ite_eq_right (by rw [← hk, ← hX]; exact h), hm]


private theorem get_imm (b : Pion.ImmBytes) (i : I32) (lo : 0 ≤ i.val) (hi : i.val < b.val.length) :
    Spec (b.get i) (fun _ => True) :=
  get_exists ⟨b.val⟩ i lo hi

private theorem magic_terminates (data : Pion.Bytes) (hlen : 100 ≤ data.val.length) :
    Spec (parse_header_loop0 data (Pion.ImmBytes.from_string "SQLite format 3") 0#i32)
      (fun out => match out with | .inl r => r = .Err .Corrupt | .inr _ => True) := by
  let magic := Pion.ImmBytes.from_string "SQLite format 3"
  have hmagic : magic.val.length = 15 := by decide
  unfold parse_header_loop0
  refine spec_loop _ (fun i : I32 => 0 ≤ i.val ∧ i.val ≤ 15)
    (fun i => (15 - i.val).toNat) _ ?_ _ ⟨by decide, by decide⟩
  intro i ⟨hi0, hi1⟩
  unfold parse_header_loop0.body
  split
  · rename_i hi
    change i.val < 15 at hi
    obtain ⟨a, ha, _⟩ := get_exists data i hi0 (by omega)
    obtain ⟨b, hb, _⟩ := get_imm magic i hi0 (by omega)
    rw [ha, bind_ok, hb, bind_ok]
    split
    · exact ⟨_, rfl, rfl⟩
    · refine ⟨_, rfl, ?_⟩
      change (0 ≤ (Pion.I32.add i 1#i32).val ∧ (Pion.I32.add i 1#i32).val ≤ 15) ∧ _
      have : (1#i32 : I32).val = 1 := rfl
      rw [add_i32 _ _ (by omega) (by omega)]
      omega
  · exact ⟨_, rfl, trivial⟩

def ReservedZero (data : Pion.Bytes) : Prop :=
  ∀ i : I32, 72 ≤ i.val → i.val < 92 → data.get i = ok 0#u8

private theorem reserved_terminates (data : Pion.Bytes) (hlen : 100 ≤ data.val.length) :
    Spec (parse_header_loop1 data 72#i32) (fun out => match out with
      | .inl r => r = .Err .Corrupt
      | .inr _ => ReservedZero data) := by
  unfold parse_header_loop1
  refine spec_loop _ (fun i : I32 => 72 ≤ i.val ∧ i.val ≤ 92 ∧
    ∀ j : I32, 72 ≤ j.val → j.val < i.val → data.get j = ok 0#u8)
    (fun i => (92 - i.val).toNat) _ ?_ _ ⟨by decide, by decide, ?_⟩
  · intro i ⟨hi0, hi1, hprefix⟩
    unfold parse_header_loop1.body
    split
    · rename_i hi
      change i.val < 92 at hi
      obtain ⟨b, hb, _⟩ := get_exists data i (by omega) (by omega)
      rw [hb, bind_ok]
      split
      · exact ⟨_, rfl, rfl⟩
      · rename_i hz
        have hb0 : b = 0#u8 := by
          apply UScalar.eq_of_val_eq
          have q := congrArg IScalar.val (not_ne_iff.mp hz)
          rw [byte_value] at q
          change b.val = 0
          change (b.val : Int) = 0 at q
          omega
        refine ⟨_, rfl, ?_⟩
        have one : (1#i32 : I32).val = 1 := rfl
        have heq : (Pion.I32.add i 1#i32).val = i.val + 1 := add_i32 _ _ (by omega) (by omega)
        refine ⟨⟨by omega, by omega, ?_⟩, by omega⟩
        intro j hj0 hj1
        change j.val < (Pion.I32.add i 1#i32).val at hj1
        by_cases hj : j.val < i.val
        · exact hprefix j hj0 hj
        · have : j = i := IScalar.eq_of_val_eq (by omega)
          rwa [this, ← hb0]
    · rename_i hi
      change ¬ i.val < 92 at hi
      exact ⟨_, rfl, fun j hj0 hj1 => hprefix j hj0 (by omega)⟩
  · intro j hj0 hj1
    change j.val < 72 at hj1
    omega

private theorem be16_terminates (data : Pion.Bytes) (offset : I32)
    (lo : 0 ≤ offset.val) (hi : offset.val + 1 < data.val.length)
    (bound : offset.val + 1 ≤ 2147483647) : Spec (read_be16 data offset) (fun _ => True) := by
  unfold read_be16
  have one : (1#i32 : I32).val = 1 := rfl
  have h : (Pion.I32.add offset 1#i32).val = offset.val + 1 := add_i32 _ _ (by omega) (by omega)
  obtain ⟨_, h0, _⟩ := get_exists data offset lo (by omega)
  obtain ⟨_, h1, _⟩ := get_exists data (Pion.I32.add offset 1#i32) (by omega) (by omega)
  rw [h0, bind_ok, h1, bind_ok]
  exact ⟨_, rfl, trivial⟩

private theorem be32_terminates (data : Pion.Bytes) (offset : I32)
    (lo : 0 ≤ offset.val) (hi : offset.val + 3 < data.val.length)
    (bound : offset.val + 3 ≤ 2147483647) : Spec (read_be32 data offset) (fun _ => True) := by
  unfold read_be32
  have two : (2#i32 : I32).val = 2 := rfl
  have h : (Pion.I32.add offset 2#i32).val = offset.val + 2 := add_i32 _ _ (by omega) (by omega)
  obtain ⟨_, h0, _⟩ := be16_terminates data offset lo (by omega) (by omega)
  obtain ⟨_, h1, _⟩ := be16_terminates data (Pion.I32.add offset 2#i32) (by omega) (by omega) (by omega)
  rw [h0, bind_ok, h1, bind_ok]
  exact ⟨_, rfl, trivial⟩

private theorem valid_page_size (size : I32) (h : page_size_valid size = ok true) :
    512 ≤ size.val ∧ size.val ≤ 65536 ∧ size.val.toNat.isPowerOfTwo := by
  simp only [page_size_valid, Result.ok.injEq, Bool.and_eq_true, decide_eq_true_eq, beq_iff_eq] at h
  obtain ⟨⟨lo, hi⟩, mask⟩ := h
  change 512 ≤ size.val at lo
  change size.val ≤ 65536 at hi
  refine ⟨lo, hi, (Nat.and_sub_one_eq_zero_iff_isPowerOfTwo (by omega)).mp ?_⟩
  have one : (1#i32 : I32).val = 1 := rfl
  have hs : (Pion.I32.sub size 1#i32).val = size.val - 1 := i32_sub _ _ (by omega) (by omega)
  have asNat (v : I32) (hv : 0 ≤ v.val) : v.bv.toNat = v.val.toNat := by
    change 0 ≤ v.bv.toInt at hv
    have hm : v.bv.msb = false := by
      rw [BitVec.toInt_eq_msb_cond] at hv
      have hb := v.bv.isLt
      by_cases h : v.bv.msb = true <;> simp_all
      all_goals omega
    change v.bv.toNat = v.bv.toInt.toNat
    rw [BitVec.toInt_eq_toNat_of_msb hm]
    simp
  have hm := congrArg (fun v : I32 => v.bv.toNat) mask
  change (size.bv &&& (Pion.I32.sub size 1#i32).bv).toNat = 0 at hm
  rw [BitVec.toNat_and, asNat size (by omega), asNat _ (by omega), hs] at hm
  have hnat : (size.val - 1).toNat = size.val.toNat - 1 := by omega
  rwa [hnat] at hm

private theorem bind_ite' {p : Prop} [Decidable p] (x y : Result α) (f : α → Result β) :
    Aeneas.Std.bind (if p then x else y) f = if p then Aeneas.Std.bind x f else Aeneas.Std.bind y f := by
  split <;> rfl

def HeaderPost (data : Pion.Bytes) (r : Pion.Res DbHeader SqliteError) : Prop :=
  match r with
  | .Err e => e = .Corrupt
  | .Ok h => 512 ≤ h.page_size.val ∧ h.page_size.val ≤ 65536 ∧ h.page_size.val.toNat.isPowerOfTwo ∧
      h.usable.val = h.page_size.val - h.reserved_bytes.val ∧ 480 ≤ h.usable.val ∧
      h.schema_format.val ≤ 4 ∧ ReservedZero data

/-- Parsing always produces a SQLite result for every representable input buffer. -/
theorem parse_header_terminates (data : Pion.Bytes) (hsize : data.val.length ≤ 2147483647) :
    Spec (parse_header data) (HeaderPost data) := by
  obtain ⟨len, hlen, hlenval⟩ : Spec data.length (fun n => n.val = data.val.length) := by
    unfold Pion.Bytes.length Pion.lengthOf
    rw [dite_eq_left hsize]
    exact ⟨_, rfl, by simp⟩
  unfold parse_header
  rw [hlen, bind_ok]
  split
  · exact ⟨_, rfl, rfl⟩
  · rename_i hge
    change ¬ len.val < 100 at hge
    have h100 : 100 ≤ data.val.length := by omega
    have fixedGet (n : I32) (lo : 0 ≤ n.val) (hi : n.val < 100) :=
      get_exists data n lo (by omega)
    obtain ⟨m, hm, hmp⟩ := magic_terminates data h100
    dsimp only
    rw [hm, bind_ok]
    cases m with
    | inl r => exact ⟨_, rfl, by rw [hmp]; rfl⟩
    | inr _ =>
      obtain ⟨_, h15, _⟩ := fixedGet 15#i32 (by decide) (by decide)
      rw [h15, bind_ok]
      dsimp only
      split
      · exact ⟨_, rfl, rfl⟩
      · obtain ⟨_, h16, _⟩ := be16_terminates data 16#i32 (by decide) (by change 17 < _; omega) (by decide)
        obtain ⟨reserve, h20, _⟩ := fixedGet 20#i32 (by decide) (by decide)
        obtain ⟨_, h18, _⟩ := fixedGet 18#i32 (by decide) (by decide)
        obtain ⟨_, h19, _⟩ := fixedGet 19#i32 (by decide) (by decide)
        obtain ⟨_, h21, _⟩ := fixedGet 21#i32 (by decide) (by decide)
        obtain ⟨_, h22, _⟩ := fixedGet 22#i32 (by decide) (by decide)
        obtain ⟨_, h23, _⟩ := fixedGet 23#i32 (by decide) (by decide)
        rw [h16, bind_ok, h20, bind_ok, h18, bind_ok, h19, bind_ok]
        generalize (if _ = (1#i32 : I32) then 65536#i32 else _) = size
        obtain ⟨valid, heq⟩ : ∃ b, page_size_valid size = ok b := ⟨_, rfl⟩
        rw [heq, bind_ok]
        simp only [h21, h22, h23, bind_ok, ← apply_ite (fun b : Bool => ok b)]
        split
        · exact ⟨_, rfl, rfl⟩
        · rename_i hguards
          have hbase := hguards
          simp only [Bool.or_eq_true, Bool.not_eq_true, decide_eq_true_eq, not_or, not_lt] at hbase
          have hValid : valid = true := by have h := hbase.1.1.1.1.1; cases valid <;> simp_all
          have hu : 480 ≤ (Pion.I32.sub size (Pion.U8.to_int reserve)).val := hbase.1.1.1.1.2
          obtain ⟨schema, h44, _⟩ := be32_terminates data 44#i32 (by decide) (by change 47 < _; omega) (by decide)
          obtain ⟨encoding, h56, _⟩ := be32_terminates data 56#i32 (by decide) (by change 59 < _; omega) (by decide)
          obtain ⟨r, hr, hrp⟩ := reserved_terminates data h100
          have hsval (hs : ¬ schema > 4#u32) : (Pion.U32.to_int schema).val ≤ 4 := by
            change ¬ 4 < schema.val at hs
            rw [Pion.U32.to_int, UScalar.hcast_val_eq]
            change (schema.val : Int).bmod 4294967296 ≤ 4
            rw [Int.bmod_eq_of_le (by omega) (by omega)]
            omega
          have hpage := valid_page_size size (heq.trans (congrArg Result.ok hValid))
          have hreserve := byte_value reserve
          have hv : reserve.val < 256 := by scalar_tac
          have husable : (Pion.I32.sub size (Pion.U8.to_int reserve)).val = size.val - (Pion.U8.to_int reserve).val :=
            i32_sub _ _ (by have := hpage.1; omega) (by have := hpage.2.1; omega)
          cases r with
          | inl err =>
            change err = .Err .Corrupt at hrp
            subst err
            simp only [bind_ite', h44, h56, hr, bind_ok]
            repeat' first | exact ⟨_, rfl, rfl⟩ | split
          | inr _ =>
            simp only [bind_ite', h44, h56, hr, bind_ok]
            repeat' first | exact ⟨_, rfl, rfl⟩ | split
            all_goals exact ⟨_, rfl, hpage.1, hpage.2.1, hpage.2.2, husable, hu, hsval (by assumption), hrp⟩

/-- A successful parse certifies the geometry and the 20 reserved header bytes. -/
theorem parse_header_geometry (data : Pion.Bytes) (header : DbHeader)
    (hsize : data.val.length ≤ 2147483647) (h : parse_header data = ok (.Ok header)) :
    512 ≤ header.page_size.val ∧ header.page_size.val ≤ 65536 ∧ header.page_size.val.toNat.isPowerOfTwo ∧
      header.usable.val = header.page_size.val - header.reserved_bytes.val ∧ 480 ≤ header.usable.val ∧
      header.schema_format.val ≤ 4 ∧ ReservedZero data := by
  obtain ⟨r, hr, hpost⟩ := parse_header_terminates data hsize
  have he := Result.ok.injEq.mp (hr.symm.trans h)
  rw [he] at hpost
  exact hpost

private theorem u64_sub_exact (x y : U64) (h : y.val ≤ x.val) :
    (Pion.U64.sub x y).val = x.val - y.val := by
  change (x.bv - y.bv).toNat = _
  exact BitVec.toNat_sub_of_le h

/-- A legal usable size makes overflow-page counting total, including at the maximum payload size. -/
theorem overflow_pages_matches_spec (usable : I32) (payload : U64) (leaf : Bool)
    (lo : 480 ≤ usable.val) (hi : usable.val ≤ 65536) :
    ∃ (localBytes : I32) (pages : U64),
      local_payload usable payload leaf = ok (.Ok localBytes) ∧
      overflow_pages usable payload leaf = ok (.Ok pages) ∧
      (pages.val : Int) =
        if (payload.val : Int) ≤ localBytes.val then 0
        else 1 + ((payload.val : Int) - localBytes.val - 1) / (usable.val - 4) := by
  obtain ⟨_, hlocal, n, rfl, hn⟩ := local_payload_matches_spec usable payload leaf lo hi
  have hbounds : 0 ≤ n.val ∧ n.val ≤ payload.val := by
    rw [hn, payloadSpec]
    have hm : 0 ≤ minPayload usable.val ∧ minPayload usable.val ≤ maxPayload usable.val leaf := by
      cases leaf <;> simp [minPayload, maxPayload] <;> omega
    have hrem := Int.emod_nonneg ((payload.val : Int) - minPayload usable.val) (by omega : usable.val - 4 ≠ 0)
    split
    · omega
    · split <;> omega
  have h4 : (4#i32 : I32).val = 4 := rfl
  have hc : (Pion.I32.sub usable 4#i32).val = usable.val - 4 :=
    (i32_sub _ _ (by omega) (by omega)).trans (by rw [h4])
  let cap := Pion.I64.to_uint64 (Pion.I32.to_int64 (Pion.I32.sub usable 4#i32))
  have capVal : (cap.val : Int) = usable.val - 4 := (i32_to_u64 _ (by omega)).trans hc
  let used := Pion.I64.to_uint64 (Pion.I32.to_int64 n)
  have usedVal : (used.val : Int) = n.val := i32_to_u64 n hbounds.1
  let remaining := Pion.U64.sub payload used
  have hr : (remaining.val : Int) = (payload.val : Int) - n.val := by
    change ((Pion.U64.sub payload used).val : Int) = _
    rw [u64_sub_exact _ _ (by omega)]
    omega
  suffices h : ∃ pages : U64, overflow_pages usable payload leaf = ok (.Ok pages) ∧
      (pages.val : Int) = if (payload.val : Int) ≤ n.val then 0
        else 1 + ((payload.val : Int) - n.val - 1) / (usable.val - 4) by
    obtain ⟨pages, hresult, hpages⟩ := h
    exact ⟨n, pages, hlocal, hresult, hpages⟩
  unfold overflow_pages
  rw [hlocal, bind_ok]
  change ∃ _ : U64, (if remaining = 0#u64 then ok (Pion.Res.Ok (E := SqliteError) 0#u64) else do
      let q ← Pion.U64.div (Pion.U64.sub remaining 1#u64) cap
      ok (Pion.Res.Ok (Pion.U64.add 1#u64 q))) = _ ∧ _
  split
  · rename_i hz
    have hv := congrArg UScalar.val hz
    change remaining.val = 0 at hv
    exact ⟨_, rfl, by rw [ite_eq_left (by omega)]; rfl⟩
  · rename_i hz
    have hpos : 0 < remaining.val := by
      by_contra! h
      exact hz (UScalar.eq_of_val_eq (by change remaining.val = 0; omega))
    let top := Pion.U64.sub remaining 1#u64
    have ht : (top.val : Int) = (payload.val : Int) - n.val - 1 := by
      change ((Pion.U64.sub remaining 1#u64).val : Int) = _
      rw [u64_sub_exact _ _ (by change 1 ≤ remaining.val; omega)]
      change ((remaining.val - 1 : Nat) : Int) = _
      omega
    obtain ⟨q, hq, hv⟩ := spec_wp (Pion.U64.div_spec top (by omega : cap.val ≠ 0))
    rw [hq, bind_ok]
    refine ⟨_, rfl, ?_⟩
    rw [ite_eq_right (by omega)]
    have hqBound : q.val ≤ top.val := by rw [hv]; exact Nat.div_le_self _ _
    have htop : top.val < 18446744073709551615 := by
      have raw := U64.lt_succ_max payload
      omega
    change (((1#64 + q.bv).toNat : Nat) : Int) = _
    rw [BitVec.toNat_add, Nat.mod_eq_of_lt (by change 1 + q.val < 18446744073709551616; omega)]
    change ((1 + q.val : Nat) : Int) = _
    rw [hv, Int.natCast_add, Int.natCast_ediv, ht, capVal]
    rfl

theorem overflow_pages_zero_of_local (usable localBytes : I32) (payload : U64) (leaf : Bool)
    (lo : 480 ≤ usable.val) (hi : usable.val ≤ 65536)
    (hl : local_payload usable payload leaf = ok (.Ok localBytes)) (hp : (payload.val : Int) ≤ localBytes.val) :
    overflow_pages usable payload leaf = ok (.Ok 0#u64) := by
  obtain ⟨n, pages, hn, hpages, hval⟩ := overflow_pages_matches_spec usable payload leaf lo hi
  have he := Pion.Res.Ok.inj (Result.ok.injEq.mp (hn.symm.trans hl))
  subst n
  rw [ite_eq_left hp] at hval
  have hzero : pages = 0#u64 := UScalar.eq_of_val_eq (by change pages.val = 0; omega)
  simpa only [hzero] using hpages

private def siblingExample : Bool :=
  let cell (key : U8) := key :: List.replicate 63 0#u8
  let right : Pion.Bytes := ⟨[0#u8, 3#u8] ++ cell 1#u8 ++ cell 2#u8 ++ cell 3#u8⟩
  let empty : Pion.Bytes := ⟨List.replicate 194 0#u8⟩
  let result : Result Bool := do
    let (status, parent, left, middle, right, _) ←
      balance_siblings ⟨[0#u8, 0#u8]⟩ empty empty right ⟨List.replicate 64 0#u8⟩
    ok (match status with
      | .Err _ => false
      | .Ok _ => parent.val == [1#u8, 2#u8] &&
        left.val[2]? == some 1#u8 && middle.val[2]? == some 2#u8 && right.val[2]? == some 3#u8)
  result.reducesTo true

/-- info: true -/
#guard_msgs in
#eval siblingExample


private theorem of_bind_ok {α β : Type} {r : Result α} {f : α → Result β} {y : β}
    (h : (r >>= f) = ok y) : ∃ x, r = ok x ∧ f x = ok y := by
  cases r <;> simp_all [bind_tc_eq]

theorem insert_cell_err_unchanged
    (page out cell : Pion.Bytes) (layout : PageLayout) (lengths : Pion.Array I32)
    (slot : I32) (error : SqliteError)
    (h : insert_cell page layout lengths slot cell = ok (.Err error, out)) :
    out = page := by
  unfold insert_cell at h
  obtain ⟨_, _, h⟩ := of_bind_ok h
  obtain ⟨r, _, h⟩ := of_bind_ok h
  cases r with
  | Err e =>
    exact (congrArg Prod.snd ((Result.ok.injEq ..).mp h)).symm
  | Ok plan =>
    obtain ⟨fits, _, h⟩ := of_bind_ok h
    cases fits
    · exact (congrArg Prod.snd ((Result.ok.injEq ..).mp h)).symm
    · obtain ⟨_, _, h⟩ := of_bind_ok h
      simp only [Result.ok.injEq, Prod.mk.injEq] at h
      cases h.1

private theorem bytes_set_model {before after : Pion.Bytes} {i : I32} {b : U8}
    (h : before.set i b = ok after) :
    after.val = before.val.set i.val.toNat b ∧ 0 ≤ i.val ∧ i.val < before.val.length := by
  unfold Pion.Bytes.set Pion.listSet at h
  split at h
  · rename_i hi
    simp only [bind_ok, Result.ok.injEq] at h
    exact ⟨(congrArg Pion.Bytes.val h).symm, hi⟩
  · simp [bind_fail] at h

private theorem set_frame {before after : Pion.Bytes} {i : I32} {b : U8} {j : Nat}
    (h : before.set i b = ok after) (hj : j ≠ i.val.toNat) :
    after.val[j]? = before.val[j]? := by
  rw [(bytes_set_model h).1, List.getElem?_set_ne (Ne.symm hj)]

private theorem write_frame {before after : Pion.Bytes} {i v : I32} {j : Nat}
    (h : write_be16 before i v = ok after)
    (h0 : j ≠ i.val.toNat) (h1 : j ≠ (Pion.I32.add i 1#i32).val.toNat) :
    after.val[j]? = before.val[j]? := by
  unfold write_be16 at h
  obtain ⟨_, _, h⟩ := of_bind_ok h
  obtain ⟨_, hs, h⟩ := of_bind_ok h
  obtain ⟨_, ht, h⟩ := of_bind_ok h
  simp only [Result.ok.injEq] at h
  subst after
  exact (set_frame ht h1).trans (set_frame hs h0)

private theorem shift_frame (slot ptr i k : I32) (page after : Pion.Bytes) (j : Nat)
    (h : apply_insert_loop0 slot ptr i page = ok (k, after))
    (hs : 0 ≤ slot.val) (hp : 0 ≤ ptr.val) (ht : ptr.val + 2 * i.val + 2 ≤ 65536)
    (hj : (j : Int) < ptr.val + 2 * (slot.val + 1) ∨ ptr.val + 2 * i.val + 2 ≤ j) :
    after.val[j]? = page.val[j]? := by
  induction n : i.val.toNat using Nat.strong_induction_on generalizing i page with
  | ind n ih =>
    rw [apply_insert_loop0, loop.eq_1] at h
    simp only [apply_insert_loop0.body] at h
    by_cases hi : slot < i
    · rw [ite_eq_left hi] at h
      change slot.val < i.val at hi
      obtain ⟨flow, hb, h⟩ := of_bind_ok h
      obtain ⟨value, _, hb⟩ := of_bind_ok hb
      obtain ⟨middle, hm, he⟩ := of_bind_ok hb
      simp only [Result.ok.injEq] at he
      subst flow
      let off := Pion.I32.add ptr (Pion.I32.mul 2#i32 i)
      have hoff : off.val = ptr.val + 2 * i.val := by
        have hmul : (Pion.I32.mul 2#i32 i).val = 2 * i.val :=
          i32_mul _ _ (by change 0 ≤ 2 * i.val; omega) (by change 2 * i.val ≤ _; omega)
        change (Pion.I32.add ptr (Pion.I32.mul 2#i32 i)).val = _
        rw [add_i32 _ _ (by omega) (by omega), hmul]
      have hsuc := add_i32 off 1#i32 (by change 0 ≤ off.val + 1; omega)
        (by change off.val + 1 ≤ _; omega)
      have hframe := write_frame hm (j := j) (by change j ≠ off.val.toNat; omega)
        (by change j ≠ (Pion.I32.add off 1#i32).val.toNat; rw [hsuc]; change j ≠ (off.val + 1).toNat; omega)
      let prev := Pion.I32.sub i 1#i32
      have hprev : prev.val = i.val - 1 :=
        i32_sub _ _ (by change -2147483648 ≤ i.val - 1; omega) (by change i.val - 1 ≤ _; omega)
      have hrec : apply_insert_loop0 slot ptr prev middle = ok (k, after) := by
        exact h
      exact (ih prev.val.toNat (by omega) prev middle hrec (by omega) (by omega) rfl).trans hframe
    · rw [ite_eq_right hi, bind_ok, Result.ok.injEq] at h
      cases h
      rfl

private theorem copy_frame (width target pos k : I32) (cell page after : Pion.Bytes) (j : Nat)
    (h : apply_insert_loop1 width target cell pos page = ok (k, after))
    (hp : 0 ≤ pos.val) (ht : 0 ≤ target.val) (hw : target.val + width.val ≤ 65536)
    (hj : (j : Int) < target.val + pos.val ∨ target.val + width.val ≤ j) :
    after.val[j]? = page.val[j]? := by
  induction n : (width.val - pos.val).toNat using Nat.strong_induction_on generalizing pos page with
  | ind n ih =>
    rw [apply_insert_loop1, loop.eq_1] at h
    simp only [apply_insert_loop1.body] at h
    by_cases hi : pos < width
    · rw [ite_eq_left hi] at h
      change pos.val < width.val at hi
      obtain ⟨flow, hb, h⟩ := of_bind_ok h
      obtain ⟨value, _, hb⟩ := of_bind_ok hb
      obtain ⟨middle, hm, he⟩ := of_bind_ok hb
      simp only [Result.ok.injEq] at he
      subst flow
      have hoff := add_i32 target pos (by omega) (by omega)
      have hframe := set_frame hm (j := j) (by rw [hoff]; omega)
      let succ := Pion.I32.add pos 1#i32
      have hsucc : succ.val = pos.val + 1 :=
        add_i32 _ _ (by change 0 ≤ pos.val + 1; omega) (by change pos.val + 1 ≤ _; omega)
      have hrec : apply_insert_loop1 width target cell succ middle = ok (k, after) := by
        exact h
      exact (ih (width.val - succ.val).toNat (by omega) succ middle hrec (by omega) (by omega) rfl).trans hframe
    · rw [ite_eq_right hi, bind_ok, Result.ok.injEq] at h
      cases h
      rfl

private theorem fit_geometry (plan : InsertPlan) (usable width : I32)
    (h : insert_plan_fits plan usable width = ok true) :
    4 ≤ width.val ∧ 0 ≤ plan.count.val ∧ 0 ≤ plan.pointers.val ∧
    plan.pointers.val + 2 * (plan.count.val + 1) ≤ plan.top.val ∧
    plan.top.val ≤ plan.target.val ∧ plan.target.val + width.val ≤ usable.val ∧
    usable.val ≤ 65536 := by
  unfold insert_plan_fits at h
  split at h
  · simp at h
  · rename_i hguard
    simp only [Result.ok.injEq, Bool.and_eq_true, decide_eq_true_eq] at h
    simp only [Bool.or_eq_true, decide_eq_true_eq, not_or, not_lt] at hguard
    obtain ⟨⟨⟨⟨⟨⟨hu, hw⟩, hwu⟩, hc⟩, hcu⟩, hp⟩, hpu⟩ := hguard
    change usable.val ≤ 65536 at hu
    change 4 ≤ width.val at hw
    change width.val ≤ usable.val at hwu
    change 0 ≤ plan.count.val at hc
    change ¬ 32768 ≤ plan.count.val at hcu
    change 0 ≤ plan.pointers.val at hp
    change plan.pointers.val ≤ usable.val at hpu
    obtain ⟨⟨he, ht⟩, hend⟩ := h
    change (_ : I32).val ≤ plan.top.val at he
    change plan.top.val ≤ plan.target.val at ht
    change plan.target.val ≤ (_ : I32).val at hend
    have hcount := add_i32 plan.count 1#i32 (by change 0 ≤ plan.count.val + 1; omega)
      (by change plan.count.val + 1 ≤ _; omega)
    change (Pion.I32.add plan.count 1#i32).val = plan.count.val + 1 at hcount
    have hmul := i32_mul 2#i32 (Pion.I32.add plan.count 1#i32)
      (by change 0 ≤ 2 * _; omega) (by change 2 * _ ≤ _; omega)
    change (Pion.I32.mul 2#i32 (Pion.I32.add plan.count 1#i32)).val =
      2 * (Pion.I32.add plan.count 1#i32).val at hmul
    have hptr := add_i32 plan.pointers (Pion.I32.mul 2#i32 (Pion.I32.add plan.count 1#i32))
      (by omega) (by omega)
    rw [hptr, hmul, hcount] at he
    rw [i32_sub _ _ (by omega) (by omega)] at hend
    exact ⟨hw, hc, hp, he, ht, by omega, hu⟩

private theorem insert_success (page out cell : Pion.Bytes) (layout : PageLayout)
    (lengths : Pion.Array I32) (slot : I32)
    (h : insert_cell page layout lengths slot cell = ok (.Ok (), out)) :
    ∃ plan width, cell.length = ok width ∧
      plan_insert page layout lengths slot width = ok (.Ok plan) ∧
      insert_plan_fits plan layout.usable width = ok true ∧
      apply_insert page layout.header plan slot cell = ok out := by
  unfold insert_cell at h
  obtain ⟨width, hw, h⟩ := of_bind_ok h
  obtain ⟨r, hr, h⟩ := of_bind_ok h
  cases r with
  | Err e => simp at h
  | Ok plan =>
    obtain ⟨fits, hf, h⟩ := of_bind_ok h
    cases fits
    · simp at h
    · obtain ⟨_, ha, h⟩ := of_bind_ok h
      simp only [Result.ok.injEq, Prod.mk.injEq] at h
      rw [h.2] at ha
      exact ⟨plan, width, hw, hr, hf, ha⟩

private theorem byte_get_of_lookup {page : Pion.Bytes} {i : I32} {b : U8}
    (hi : 0 ≤ i.val) (h : page.val[i.val.toNat]? = some b) : page.get i = ok b := by
  have hbound : i.val.toNat < page.val.length := (List.getElem?_eq_some_iff.mp h).1
  unfold Pion.Bytes.get Pion.listGet
  rw [dite_eq_left ⟨hi, by omega⟩, Result.ok.injEq]
  exact (List.getElem?_eq_some_iff.mp h).2

private theorem low_byte_val (x : I32) :
    ((Pion.I32.to_byte x).val : Int) = x.val % 256 := by
  rw [Pion.I32.to_byte, IScalar.hcast_val_eq]
  change ((x.val % 256).toNat : Int) = _
  exact Int.toNat_of_nonneg (by omega)


private theorem write_read_word {before after : Pion.Bytes} {i v : I32}
    (h : write_be16 before i v = ok after) (hv : 0 ≤ v.val) (hu : v.val < 65536)
    (hi : i.val < 2147483647) :
    read_be16 after i = ok v := by
  unfold write_be16 at h
  obtain ⟨high, hh, h⟩ := of_bind_ok h
  obtain ⟨middle, hs, h⟩ := of_bind_ok h
  obtain ⟨out, ht, h⟩ := of_bind_ok h
  simp only [Result.ok.injEq] at h
  subst out
  obtain ⟨hm, hi0, hib⟩ := bytes_set_model hs
  obtain ⟨ha, hn0, hnb⟩ := bytes_set_model ht
  let next := Pion.I32.add i 1#i32
  have hn : next.val = i.val + 1 :=
    add_i32 i 1#i32 (by change 0 ≤ i.val + 1; omega) (by change i.val + 1 ≤ _; omega)
  have hlow : after.get next = ok (Pion.I32.to_byte v) := by
    apply byte_get_of_lookup hn0
    rw [ha, List.getElem?_set_self (by omega)]
  have hhigh : after.get i = ok (Pion.I32.to_byte high) := by
    apply byte_get_of_lookup hi0
    rw [ha, List.getElem?_set_ne (show next.val.toNat ≠ i.val.toNat by omega),
      hm, List.getElem?_set_self (by omega)]
  have hshift : high.val = v.val / 256 := by
    rw [Pion.I32.shr_if] at hh
    simp only [show (8#i32 : I32).val = 8 by rfl, Int.reduceLE, Int.reduceLT, and_self,
      ite_true, Result.ok.injEq] at hh
    rw [← hh]
    change (v.bv.sshiftRight 8).toInt = _
    rw [BitVec.toInt_sshiftRight, Int.shiftRight_eq_div_pow]
    rfl
  have hhval := low_byte_val high
  have hlval := low_byte_val v
  rw [Int.emod_eq_of_lt (by omega) (by omega)] at hhval
  unfold read_be16
  rw [hhigh, bind_ok, show after.get (Pion.I32.add i 1#i32) = _ from hlow, bind_ok, Result.ok.injEq]
  apply IScalar.eq_of_val_eq
  have hhb := byte_value (Pion.I32.to_byte high)
  have hlb := byte_value (Pion.I32.to_byte v)
  let lo := Pion.U8.to_int (Pion.I32.to_byte v)
  let highWord := Pion.U8.to_int (Pion.I32.to_byte high)
  change highWord.val = ((Pion.I32.to_byte high).val : Int) at hhb
  change lo.val = ((Pion.I32.to_byte v).val : Int) at hlb
  have hm : (Pion.I32.mul highWord 256#i32).val = highWord.val * 256 :=
    i32_mul _ _ (by change 0 ≤ highWord.val * 256; omega) (by change highWord.val * 256 ≤ _; omega)
  change (Pion.I32.add (Pion.I32.mul highWord 256#i32) lo).val = v.val
  rw [add_i32 _ _ (by omega) (by omega), hm]
  omega

private theorem plan_origin (page : Pion.Bytes) (layout : PageLayout) (lengths : Pion.Array I32)
    (slot width : I32) (plan : InsertPlan)
    (hheader : layout.header.val = 0 ∨ layout.header.val = 100)
    (h : plan_insert page layout lengths slot width = ok (.Ok plan)) :
    read_be16 page (Pion.I32.add layout.header 3#i32) = ok plan.count ∧
    0 ≤ slot.val ∧ slot.val ≤ plan.count.val ∧ layout.header.val + 8 ≤ plan.pointers.val ∧
    (∃ kind size, page.get layout.header = ok kind ∧
      btree_header_size (Pion.U8.to_int kind) = ok size ∧ plan.pointers = Pion.I32.add layout.header size) ∧
    ∃ encodedTop, read_be16 page (Pion.I32.add layout.header 5#i32) = ok encodedTop ∧
      let oldTop := if encodedTop = 0#i32 then 65536#i32 else encodedTop
      oldTop.val ≤ layout.usable.val ∧
      ((plan.edit = .LowerTop ∧ plan.top = plan.target ∧ plan.target = Pion.I32.sub oldTop width) ∨
        (plan.top = oldTop ∧ ∃ (occupied : Pion.Bytes) (fragments : U8) (first : I32),
          page.get (Pion.I32.add layout.header 7#i32) = ok fragments ∧
          read_be16 page (Pion.I32.add layout.header 1#i32) = ok first ∧
          find_freeblock page width (Pion.U8.to_int fragments) layout.usable occupied oldTop first
            (Pion.I32.add layout.header 1#i32) = ok (some (plan.target, plan.edit)))) := by
  unfold plan_insert at h
  obtain ⟨badLayout, _, h⟩ := of_bind_ok h
  cases badLayout
  swap
  · simp at h
  simp only [Bool.false_eq_true, ite_false] at h
  obtain ⟨kind, hkind, h⟩ := of_bind_ok h
  obtain ⟨headerWidth, hsize, h⟩ := of_bind_ok h
  by_cases hwidth : headerWidth = 0#i32
  · simp [hwidth] at h
  have hsize' : headerWidth.val = 8 ∨ headerWidth.val = 12 := by
    unfold btree_header_size at hsize
    dsimp only at hsize
    split at hsize
    · simp only [Result.ok.injEq] at hsize
      rw [← hsize]
      exact Or.inl rfl
    · split at hsize
      · simp only [Result.ok.injEq] at hsize
        rw [← hsize]
        exact Or.inl rfl
      · split at hsize
        · simp only [Result.ok.injEq] at hsize
          rw [← hsize]
          exact Or.inr rfl
        · split at hsize <;> simp only [Result.ok.injEq] at hsize
          · rw [← hsize]
            exact Or.inr rfl
          · exact (hwidth hsize.symm).elim
  have hptr : layout.header.val + 8 ≤ (Pion.I32.add layout.header headerWidth).val := by
    rw [add_i32 _ _ (by omega) (by omega)]
    omega
  simp only [ite_eq_right hwidth] at h
  obtain ⟨count, hcount, h⟩ := of_bind_ok h
  obtain ⟨encodedTop, htop, h⟩ := of_bind_ok h
  obtain ⟨frags, hfrags, h⟩ := of_bind_ok h
  obtain ⟨_, _, h⟩ := of_bind_ok h
  generalize holdTop : (if encodedTop = 0#i32 then 65536#i32 else encodedTop) = oldTop at h
  split at h
  · simp at h
  rename_i hguard
  simp only [Bool.or_eq_true, decide_eq_true_eq, not_or, not_lt] at hguard
  obtain ⟨⟨⟨⟨⟨⟨_, hslot⟩, hslot'⟩, hbound⟩, _⟩, _⟩, _⟩ := hguard
  obtain ⟨valid, _, h⟩ := of_bind_ok h
  cases valid
  all_goals dsimp only at h
  · simp at h
  split at h
  · simp at h
  split at h
  · simp only [Result.ok.injEq, Pion.Res.Ok.injEq] at h
    subst plan
    refine ⟨hcount, hslot, hslot', hptr, ⟨kind, headerWidth, hkind, hsize, rfl⟩, encodedTop, htop, ?_⟩
    dsimp only
    rw [holdTop]
    exact ⟨hbound, Or.inl ⟨rfl, rfl, rfl⟩⟩
  · obtain ⟨first, hfirst, h⟩ := of_bind_ok h
    obtain ⟨found, hfound, h⟩ := of_bind_ok h
    cases found with
    | none => simp at h
    | some candidate =>
      cases candidate
      simp only [Result.ok.injEq, Pion.Res.Ok.injEq] at h
      subst plan
      refine ⟨hcount, hslot, hslot', hptr, ⟨kind, headerWidth, hkind, hsize, rfl⟩, encodedTop, htop, ?_⟩
      dsimp only
      rw [holdTop]
      exact ⟨hbound, Or.inr ⟨rfl, _, frags, first, hfrags, hfirst, hfound⟩⟩

def OutsideWord (j : Nat) (offset : I32) : Prop :=
  j ≠ offset.val.toNat ∧ j ≠ (Pion.I32.add offset 1#i32).val.toNat

def OutsideFreeSpaceEdit (j : Nat) (header : I32) : FreeSpaceEdit → Prop
  | .LowerTop => True
  | .ShrinkBlock block _ => OutsideWord j (Pion.I32.add block 2#i32)
  | .UnlinkBlock link _ _ =>
      OutsideWord j link ∧ j ≠ (Pion.I32.add header 7#i32).val.toNat

private theorem apply_insert_preserves
    (page out cell : Pion.Bytes) (layout : PageLayout) (plan : InsertPlan)
    (slot width : I32) (j : Nat)
    (hw : cell.length = ok width)
    (hf : insert_plan_fits plan layout.usable width = ok true)
    (ha : apply_insert page layout.header plan slot cell = ok out)
    (hslot : 0 ≤ slot.val)
    (hframe : (j : Int) < plan.pointers.val ∨
      plan.pointers.val + 2 * (plan.count.val + 1) ≤ j)
    (hcopy : (j : Int) < plan.target.val ∨ plan.target.val + width.val ≤ j)
    (he : OutsideFreeSpaceEdit j layout.header plan.edit)
    (hslotWord : OutsideWord j (Pion.I32.add plan.pointers (Pion.I32.mul 2#i32 slot)))
    (htop : OutsideWord j (Pion.I32.add layout.header 5#i32))
    (hcount : OutsideWord j (Pion.I32.add layout.header 3#i32)) :
    out.val[j]? = page.val[j]? := by
  obtain ⟨hwmin, hc, hptr, hpend, htarget, hend, hu⟩ := fit_geometry _ _ _ hf
  unfold apply_insert at ha
  obtain ⟨edited, hedge, ha⟩ := of_bind_ok ha
  obtain ⟨⟨shiftedPos, shifted⟩, hs, ha⟩ := of_bind_ok ha
  simp only [hw, bind_ok] at ha
  obtain ⟨⟨copiedPos, copied⟩, hb, ha⟩ := of_bind_ok ha
  obtain ⟨slotted, hr, ha⟩ := of_bind_ok ha
  obtain ⟨_, htopWrite, ha⟩ := of_bind_ok ha
  obtain ⟨_, hn, ha⟩ := of_bind_ok ha
  simp only [Result.ok.injEq] at ha
  subst out
  have heq : edited.val[j]? = page.val[j]? := by
    cases edit : plan.edit with
    | LowerTop =>
      simp only [edit, Result.ok.injEq] at hedge
      rw [hedge]
    | ShrinkBlock block remainder =>
      simp only [edit] at hedge
      rw [edit] at he
      obtain ⟨_, hwrite, hret⟩ := of_bind_ok hedge
      simp only [Result.ok.injEq] at hret
      rw [hret] at hwrite
      exact write_frame hwrite he.1 he.2
    | UnlinkBlock link following fragments =>
      simp only [edit] at hedge
      rw [edit] at he
      obtain ⟨_, hlink, hfrag⟩ := of_bind_ok hedge
      obtain ⟨_, hset, hret⟩ := of_bind_ok hfrag
      simp only [Result.ok.injEq] at hret
      rw [hret] at hset
      exact (set_frame hset he.2).trans (write_frame hlink he.1.1 he.1.2)
  have hshift := shift_frame _ _ _ _ _ _ j hs hslot hptr (by omega) (by omega)
  have hcell := copy_frame _ _ _ _ _ _ _ j hb (by change 0 ≤ (0 : Int); omega)
    (by omega) (by omega) (by change _ < plan.target.val + 0 ∨ _; omega)
  exact (write_frame hn hcount.1 hcount.2).trans
    ((write_frame htopWrite htop.1 htop.2).trans
      ((write_frame hr hslotWord.1 hslotWord.2).trans (hcell.trans (hshift.trans heq))))

/-- A finite decoded freeblock chain whose extents exclude the old cell byte.
    The head is read from the original page, and every successor and extent
    comes from that same page. -/
inductive CellOutsideFreeChain (page : Pion.Bytes) (j : Nat) : I32 → Prop
  | endChain : CellOutsideFreeChain page j 0#i32
  | nextBlock (block next size : I32)
      (hb : 0 < block.val) (hs : 4 ≤ size.val) (hu : block.val + size.val ≤ 65536)
      (hnext : read_be16 page block = ok next)
      (hsize : read_be16 page (Pion.I32.add block 2#i32) = ok size)
      (hout : (j : Int) < block.val ∨ block.val + size.val ≤ j)
      (tail : CellOutsideFreeChain page j next) : CellOutsideFreeChain page j block

private theorem freeblock_preserves (page occupied : Pion.Bytes) (j : Nat)
    (width fragments usable top header : I32)
    (hw : 4 ≤ width.val) (hw' : width.val ≤ 65536)
    (hfrag : j ≠ (Pion.I32.add header 7#i32).val.toNat)
    {block link target : I32} {edit : FreeSpaceEdit}
    (chain : CellOutsideFreeChain page j block) (hlink : OutsideWord j link)
    (h : find_freeblock_loop0 page width fragments usable occupied top block link =
      ok (.inl (some (target, edit)))) :
    ((j : Int) < target.val ∨ target.val + width.val ≤ j) ∧
      OutsideFreeSpaceEdit j header edit := by
  induction chain generalizing link with
  | endChain =>
    rw [find_freeblock_loop0, loop.eq_1] at h
    simp [find_freeblock_loop0.body] at h
  | nextBlock block next size hb hs hu hnext hsize hout tail ih =>
    have hne : block ≠ 0#i32 := by
      intro e
      rw [e] at hb
      exact (by decide : ¬ 0 < (0#i32 : I32).val) hb
    have remVal : (Pion.I32.sub size width).val = size.val - width.val :=
      i32_sub _ _ (by omega) (by omega)
    have hblockWord : OutsideWord j block := by
      have h1 : (Pion.I32.add block 1#i32).val = block.val + 1 :=
        add_i32 _ _ (by change 0 ≤ block.val + 1; omega) (by change block.val + 1 ≤ _; omega)
      exact ⟨by omega, by omega⟩
    rw [find_freeblock_loop0, loop.eq_1] at h
    simp only [find_freeblock_loop0.body, ite_eq_left hne, hnext, hsize, bind_ok] at h
    by_cases hsplit : Pion.I32.sub size width ≥ 4#i32
    · rw [ite_eq_left hsplit, bind_ok] at h
      simp only [Result.ok.injEq, Sum.inl.injEq, Option.some.injEq, Prod.mk.injEq] at h
      obtain ⟨htarget, hedit⟩ := h
      subst target edit
      change 4 ≤ (Pion.I32.sub size width).val at hsplit
      have hp := add_i32 block (Pion.I32.sub size width) (by omega) (by omega)
      have h2 : (Pion.I32.add block 2#i32).val = block.val + 2 :=
        add_i32 _ _ (by change 0 ≤ block.val + 2; omega) (by change block.val + 2 ≤ _; omega)
      have h3 : (Pion.I32.add (Pion.I32.add block 2#i32) 1#i32).val = block.val + 3 := by
        rw [add_i32 _ _ (by change 0 ≤ (Pion.I32.add block 2#i32).val + 1; omega)
          (by change (Pion.I32.add block 2#i32).val + 1 ≤ _; omega)]
        change (Pion.I32.add block 2#i32).val + 1 = _
        omega
      exact ⟨by omega, by exact ⟨by omega, by omega⟩⟩
    · rw [ite_eq_right hsplit] at h
      obtain ⟨flow, hbody, h⟩ := of_bind_ok h
      obtain ⟨selection, hs', hflow⟩ := of_bind_ok hbody
      cases selection with
      | inr u =>
        cases u
        simp only [Result.ok.injEq] at hflow
        subst flow
        exact ih hblockWord h
      | inl chosen =>
        simp only [Result.ok.injEq] at hflow
        subst flow
        simp only [Result.ok.injEq, Sum.inl.injEq] at h
        subst chosen
        split at hs'
        · rename_i hrem
          simp only [Bool.and_eq_true, decide_eq_true_eq] at hrem
          have hrem0 : 0 ≤ (Pion.I32.sub size width).val := hrem.1
          obtain ⟨_, _, hs'⟩ := of_bind_ok hs'
          split at hs'
          · simp only [Result.ok.injEq, Sum.inl.injEq, Option.some.injEq, Prod.mk.injEq] at hs'
            obtain ⟨htarget, hedit⟩ := hs'
            subst target edit
            exact ⟨by omega, ⟨hlink, hfrag⟩⟩
          · simp at hs'
        · simp at hs'

/-- The byte is in the original cell-content area, outside every freeblock
    that can be reached from the original page header. In a valid slot page
    every byte of each original cell meets these conditions. -/
def ProtectedCellByte (page : Pion.Bytes) (layout : PageLayout) (j : Nat) : Prop :=
  ∃ encodedTop, read_be16 page (Pion.I32.add layout.header 5#i32) = ok encodedTop ∧
    let oldTop := if encodedTop = 0#i32 then 65536#i32 else encodedTop
    layout.header.val + 8 ≤ oldTop.val ∧ oldTop.val ≤ j ∧
    ∀ first, read_be16 page (Pion.I32.add layout.header 1#i32) = ok first →
      CellOutsideFreeChain page j first

private theorem outside_header_word (header delta : I32) (j : Nat)
    (hh : header.val = 0 ∨ header.val = 100) (hd : 0 ≤ delta.val ∧ delta.val ≤ 5)
    (hj : header.val + 8 ≤ j) :
    OutsideWord j (Pion.I32.add header delta) := by
  have h0 := add_i32 header delta (by omega) (by omega)
  have h1 := add_i32 (Pion.I32.add header delta) 1#i32
    (by change 0 ≤ (Pion.I32.add header delta).val + 1; omega)
    (by change (Pion.I32.add header delta).val + 1 ≤ _; omega)
  change j ≠ (Pion.I32.add header delta).val.toNat ∧
    j ≠ (Pion.I32.add (Pion.I32.add header delta) 1#i32).val.toNat
  change (Pion.I32.add (Pion.I32.add header delta) 1#i32).val =
    (Pion.I32.add header delta).val + 1 at h1
  omega

theorem insert_cell_preserves_old_cell_byte
    (page out cell : Pion.Bytes) (layout : PageLayout) (lengths : Pion.Array I32)
    (slot : I32) (j : Nat) (hheader : layout.header.val = 0 ∨ layout.header.val = 100)
    (hbyte : ProtectedCellByte page layout j)
    (h : insert_cell page layout lengths slot cell = ok (.Ok (), out)) :
    out.val[j]? = page.val[j]? := by
  obtain ⟨plan, width, hw, hp, hf, ha⟩ := insert_success page out cell layout lengths slot h
  obtain ⟨_, hslot, hslot', _, _, encodedTop, hold, htopBound, halloc⟩ :=
    plan_origin _ _ _ _ _ _ hheader hp
  obtain ⟨oldWord, hold', hhead, hj, hchain⟩ := hbyte
  rw [hold, Result.ok.injEq] at hold'
  subst oldWord
  let oldTop := if encodedTop = 0#i32 then 65536#i32 else encodedTop
  change layout.header.val + 8 ≤ oldTop.val at hhead
  change oldTop.val ≤ (j : Int) at hj
  change oldTop.val ≤ layout.usable.val at htopBound
  obtain ⟨hwidth, hc, hptr, hpend, htarget, hend, hu⟩ := fit_geometry _ _ _ hf
  have hcell : plan.top.val ≤ oldTop.val ∧
      ((j : Int) < plan.target.val ∨ plan.target.val + width.val ≤ j) ∧
      OutsideFreeSpaceEdit j layout.header plan.edit := by
    rcases halloc with ⟨he, ht, htarget⟩ | ⟨ht, occupied, fragments, first, _, hfirst, hfind⟩
    · change plan.target = Pion.I32.sub oldTop width at htarget
      rw [ht, htarget, he]
      have hs := i32_sub oldTop width (by omega) (by omega)
      exact ⟨by omega, Or.inr (by omega), trivial⟩
    · refine ⟨by rw [ht], ?_⟩
      unfold find_freeblock at hfind
      obtain ⟨r, hr, hs⟩ := of_bind_ok hfind
      cases r with
      | inr => simp at hs
      | inl result =>
        simp only [Result.ok.injEq] at hs
        subst result
        have hfrag : j ≠ (Pion.I32.add layout.header 7#i32).val.toNat := by
          have h7 : (Pion.I32.add layout.header 7#i32).val = layout.header.val + 7 :=
            add_i32 _ _ (by change 0 ≤ layout.header.val + 7; omega)
              (by change layout.header.val + 7 ≤ _; omega)
          omega
        exact freeblock_preserves page occupied j width (Pion.U8.to_int fragments) layout.usable _ layout.header
          hwidth (by omega) hfrag (hchain first hfirst)
          (outside_header_word layout.header 1#i32 j hheader (by decide) (by omega)) hr
  obtain ⟨htop, hcopy, he⟩ := hcell
  have hslotWord : OutsideWord j (Pion.I32.add plan.pointers (Pion.I32.mul 2#i32 slot)) := by
    let offset := Pion.I32.add plan.pointers (Pion.I32.mul 2#i32 slot)
    have hm : (Pion.I32.mul 2#i32 slot).val = 2 * slot.val :=
      i32_mul _ _ (by change 0 ≤ 2 * slot.val; omega) (by change 2 * slot.val ≤ _; omega)
    have h0 : offset.val = plan.pointers.val + 2 * slot.val := by
      change (Pion.I32.add plan.pointers (Pion.I32.mul 2#i32 slot)).val = _
      rw [add_i32 _ _ (by omega) (by omega), hm]
    have h1 : (Pion.I32.add offset 1#i32).val = offset.val + 1 :=
      add_i32 _ _ (by change 0 ≤ offset.val + 1; omega) (by change offset.val + 1 ≤ _; omega)
    exact ⟨by change j ≠ offset.val.toNat; omega,
      by change j ≠ (Pion.I32.add offset 1#i32).val.toNat; omega⟩
  exact apply_insert_preserves page out cell layout plan slot width j hw hf ha hslot
    (Or.inr (by omega)) hcopy he hslotWord
    (outside_header_word layout.header 5#i32 j hheader (by decide) (by omega))
    (outside_header_word layout.header 3#i32 j hheader (by decide) (by omega))

private theorem byte_lookup_of_get {page : Pion.Bytes} {i : I32} {b : U8}
    (h : page.get i = ok b) : 0 ≤ i.val ∧ page.val[i.val.toNat]? = some b := by
  unfold Pion.Bytes.get Pion.listGet at h
  split at h
  · rename_i hi
    simp only [Result.ok.injEq] at h
    have hlo := hi.1
    have hhi := hi.2
    exact ⟨hlo, List.getElem?_eq_some_iff.mpr ⟨by omega, h⟩⟩
  · simp at h

private theorem read_word_frame {before after : Pion.Bytes} {i j v w : I32}
    (hr : read_be16 before i = ok v) (hw : write_be16 before j w = ok after)
    (ha : OutsideWord i.val.toNat j)
    (hb : OutsideWord (Pion.I32.add i 1#i32).val.toNat j) :
    read_be16 after i = ok v := by
  unfold read_be16 at hr ⊢
  obtain ⟨a, hgetA, hr⟩ := of_bind_ok hr
  obtain ⟨b, hgetB, hr⟩ := of_bind_ok hr
  obtain ⟨ha0, ha1⟩ := byte_lookup_of_get hgetA
  obtain ⟨hb0, hb1⟩ := byte_lookup_of_get hgetB
  have hgetA' := byte_get_of_lookup ha0 ((write_frame hw ha.1 ha.2).trans ha1)
  have hgetB' := byte_get_of_lookup hb0 ((write_frame hw hb.1 hb.2).trans hb1)
  rw [hgetA', bind_ok, hgetB', bind_ok]
  exact hr

private theorem separated_words (i j : I32)
    (hi : 0 ≤ i.val) (hj : 0 ≤ j.val) (hi' : i.val < 2147483647) (hj' : j.val < 2147483647)
    (hsep : i.val + 2 ≤ j.val ∨ j.val + 2 ≤ i.val) :
    OutsideWord i.val.toNat j ∧ OutsideWord (Pion.I32.add i 1#i32).val.toNat j := by
  have his : (Pion.I32.add i 1#i32).val = i.val + 1 :=
    add_i32 _ _ (by change 0 ≤ i.val + 1; omega) (by change i.val + 1 ≤ _; omega)
  have hjs : (Pion.I32.add j 1#i32).val = j.val + 1 :=
    add_i32 _ _ (by change 0 ≤ j.val + 1; omega) (by change j.val + 1 ≤ _; omega)
  unfold OutsideWord
  omega

/-- Successful execution stores count + 1, the planned content top and the
    inserted cell pointer in the returned page. The new pointer array ends
    at or before top, and the complete new cell fits in the usable region. -/
theorem insert_cell_writes_geometry (page out cell : Pion.Bytes) (layout : PageLayout)
    (lengths : Pion.Array I32) (slot : I32)
    (hheader : layout.header.val = 0 ∨ layout.header.val = 100)
    (h : insert_cell page layout lengths slot cell = ok (.Ok (), out)) :
    ∃ (plan : InsertPlan) (width oldCount newCount top target : I32),
      plan_insert page layout lengths slot width = ok (.Ok plan) ∧ cell.length = ok width ∧
      read_be16 page (Pion.I32.add layout.header 3#i32) = ok oldCount ∧
      read_be16 out (Pion.I32.add layout.header 3#i32) = ok newCount ∧
      read_be16 out (Pion.I32.add layout.header 5#i32) = ok top ∧
      read_be16 out (Pion.I32.add plan.pointers (Pion.I32.mul 2#i32 slot)) = ok target ∧
      top = plan.top ∧ target = plan.target ∧ newCount.val = oldCount.val + 1 ∧
      4 ≤ width.val ∧ plan.pointers.val + 2 * newCount.val ≤ top.val ∧
      top.val ≤ target.val ∧ target.val + width.val ≤ layout.usable.val := by
  obtain ⟨plan, width, hw, hp, hf, ha⟩ := insert_success page out cell layout lengths slot h
  obtain ⟨hold, hslot, hslot', hptrStart, _⟩ := plan_origin _ _ _ _ _ _ hheader hp
  obtain ⟨hwmin, hc, hptr, hpend, htarget, hend, hu⟩ := fit_geometry _ _ _ hf
  unfold apply_insert at ha
  obtain ⟨_, _, ha⟩ := of_bind_ok ha
  obtain ⟨⟨_, _⟩, _, ha⟩ := of_bind_ok ha
  simp only [hw, bind_ok] at ha
  obtain ⟨⟨_, _⟩, _, ha⟩ := of_bind_ok ha
  obtain ⟨_, hslotWrite, ha⟩ := of_bind_ok ha
  obtain ⟨_, htopWrite, ha⟩ := of_bind_ok ha
  obtain ⟨_, hcountWrite, ha⟩ := of_bind_ok ha
  simp only [Result.ok.injEq] at ha
  subst out
  let countOffset := Pion.I32.add layout.header 3#i32
  let topOffset := Pion.I32.add layout.header 5#i32
  let slotOffset := Pion.I32.add plan.pointers (Pion.I32.mul 2#i32 slot)
  have hco : countOffset.val = layout.header.val + 3 :=
    add_i32 _ _ (by change 0 ≤ layout.header.val + 3; omega)
      (by change layout.header.val + 3 ≤ _; omega)
  have hto : topOffset.val = layout.header.val + 5 :=
    add_i32 _ _ (by change 0 ≤ layout.header.val + 5; omega)
      (by change layout.header.val + 5 ≤ _; omega)
  have hmul : (Pion.I32.mul 2#i32 slot).val = 2 * slot.val :=
    i32_mul _ _ (by change 0 ≤ 2 * slot.val; omega) (by change 2 * slot.val ≤ _; omega)
  have hso : slotOffset.val = plan.pointers.val + 2 * slot.val := by
    change (Pion.I32.add plan.pointers (Pion.I32.mul 2#i32 slot)).val = _
    rw [add_i32 _ _ (by omega) (by omega), hmul]
  let count := Pion.I32.add plan.count 1#i32
  have hc' : count.val = plan.count.val + 1 :=
    add_i32 _ _ (by change 0 ≤ plan.count.val + 1; omega)
      (by change plan.count.val + 1 ≤ _; omega)
  have hsc := separated_words slotOffset countOffset (by omega) (by omega) (by omega)
    (by omega) (by omega)
  have hst := separated_words slotOffset topOffset (by omega) (by omega) (by omega)
    (by omega) (by omega)
  have htc := separated_words topOffset countOffset (by omega) (by omega) (by omega)
    (by omega) (by omega)
  have hcRead := write_read_word (i := countOffset) (v := count) hcountWrite
    (by omega) (by omega) (by omega)
  have htRead := write_read_word (i := topOffset) htopWrite (by omega) (by omega) (by omega)
  have hsRead := write_read_word (i := slotOffset) hslotWrite (by omega) (by omega) (by omega)
  refine ⟨plan, width, plan.count, count, plan.top, plan.target, hp, hw, hold, hcRead,
    read_word_frame htRead hcountWrite htc.1 htc.2,
    read_word_frame (read_word_frame hsRead htopWrite hst.1 hst.2) hcountWrite hsc.1 hsc.2,
    rfl, rfl, hc', hwmin, ?_, htarget, hend⟩
  omega

private def slotAddress (p k : I32) : I32 :=
  Pion.I32.add p (Pion.I32.mul 2#i32 k)

private theorem slot_address_value (p k : I32) (hp : 0 ≤ p.val) (hk : 0 ≤ k.val)
    (h : p.val + 2 * k.val ≤ 65536) : (slotAddress p k).val = p.val + 2 * k.val := by
  have hm : (Pion.I32.mul 2#i32 k).val = 2 * k.val :=
    i32_mul _ _ (by change 0 ≤ 2 * k.val; omega) (by change 2 * k.val ≤ _; omega)
  unfold slotAddress
  rw [add_i32 _ _ (by omega) (by omega), hm]

private theorem add_one_value (x : I32) (h0 : 0 ≤ x.val) (h1 : x.val < 2147483647) :
    (Pion.I32.add x 1#i32).val = x.val + 1 :=
  add_i32 _ _ (by change 0 ≤ x.val + 1; omega) (by change x.val + 1 ≤ _; omega)

private theorem read_word_by_bytes {before after : Pion.Bytes} {i v : I32}
    (hr : read_be16 before i = ok v)
    (h : ∀ j, j = i.val.toNat ∨ j = (Pion.I32.add i 1#i32).val.toNat →
      after.val[j]? = before.val[j]?) : read_be16 after i = ok v := by
  unfold read_be16 at hr ⊢
  obtain ⟨a, hgetA, hr⟩ := of_bind_ok hr
  obtain ⟨b, hgetB, hr⟩ := of_bind_ok hr
  obtain ⟨ha0, ha1⟩ := byte_lookup_of_get hgetA
  obtain ⟨hb0, hb1⟩ := byte_lookup_of_get hgetB
  rw [byte_get_of_lookup ha0 ((h _ (Or.inl rfl)).trans ha1), bind_ok,
    byte_get_of_lookup hb0 ((h _ (Or.inr rfl)).trans hb1), bind_ok]
  exact hr

private theorem read_word_range {page : Pion.Bytes} {i v : I32}
    (hr : read_be16 page i = ok v) : 0 ≤ v.val ∧ v.val < 65536 := by
  unfold read_be16 at hr
  obtain ⟨a, _, hr⟩ := of_bind_ok hr
  obtain ⟨b, _, hr⟩ := of_bind_ok hr
  simp only [Result.ok.injEq] at hr
  subst v
  have ha := byte_value a
  have hb := byte_value b
  have hab : a.val < 256 ∧ b.val < 256 := ⟨U8.lt_succ_max a, U8.lt_succ_max b⟩
  have hm : (Pion.I32.mul (Pion.U8.to_int a) 256#i32).val = (a.val : Int) * 256 := by
    rw [i32_mul _ _ (by change 0 ≤ _ * 256; omega) (by change _ * 256 ≤ _; omega), ha]
    rfl
  rw [add_i32 _ _ (by omega) (by omega), hm, hb]
  omega

private theorem shift_slot (slot ptr i k j v : I32) (page after : Pion.Bytes)
    (h : apply_insert_loop0 slot ptr i page = ok (k, after))
    (hs : 0 ≤ slot.val) (hp : 0 ≤ ptr.val) (ht : ptr.val + 2 * i.val + 2 ≤ 65536)
    (hj0 : 0 ≤ j.val) (hji : j.val < i.val)
    (hr : read_be16 page (slotAddress ptr j) = ok v) :
    read_be16 after (slotAddress ptr (if j < slot then j else Pion.I32.add j 1#i32)) = ok v := by
  induction n : i.val.toNat using Nat.strong_induction_on generalizing i page with
  | ind n ih =>
    rw [apply_insert_loop0, loop.eq_1] at h
    simp only [apply_insert_loop0.body] at h
    by_cases hi : slot < i
    · rw [ite_eq_left hi] at h
      change slot.val < i.val at hi
      obtain ⟨flow, hb, h⟩ := of_bind_ok h
      obtain ⟨moved, hread, hb⟩ := of_bind_ok hb
      obtain ⟨middle, hm, he⟩ := of_bind_ok hb
      simp only [Result.ok.injEq] at he
      subst flow
      let prev := Pion.I32.sub i 1#i32
      have hprev : prev.val = i.val - 1 :=
        i32_sub _ _ (by change -2147483648 ≤ i.val - 1; omega)
          (by change i.val - 1 ≤ _; omega)
      have hrec : apply_insert_loop0 slot ptr prev middle = ok (k, after) := h
      have hao := slot_address_value ptr i hp (by omega) (by omega)
      by_cases hjlast : j = prev
      · subst j
        have hnon : ¬ prev < slot := by change ¬ prev.val < slot.val; omega
        rw [ite_eq_right hnon]
        have heq : Pion.I32.add prev 1#i32 = i :=
          IScalar.eq_of_val_eq ((add_one_value prev (by omega) (by omega)).trans (by omega))
        rw [heq]
        have hv := read_word_range hr
        change read_be16 page (slotAddress ptr prev) = ok moved at hread
        rw [hr, Result.ok.injEq] at hread
        subst moved
        have written := write_read_word (i := slotAddress ptr i) hm hv.1 hv.2 (by omega)
        apply read_word_by_bytes written
        intro b hb
        apply shift_frame _ _ _ _ _ _ _ hrec hs hp (by omega)
        right
        have hn := add_one_value (slotAddress ptr i) (by omega) (by omega)
        rcases hb with h | h <;> rw [h] <;> omega
      · have hjp : j.val < prev.val := by
          have hneq : j.val ≠ prev.val := fun h => hjlast (IScalar.eq_of_val_eq h)
          omega
        have haj := slot_address_value ptr j hp hj0 (by omega)
        have apart := separated_words (slotAddress ptr j) (slotAddress ptr i)
          (by omega) (by omega) (by omega) (by omega) (Or.inl (by omega))
        exact ih prev.val.toNat (by omega) prev middle hrec (by omega) hjp
          (read_word_frame hr hm apart.1 apart.2) rfl
    · rw [ite_eq_right hi, bind_ok, Result.ok.injEq] at h
      have hjlt : j < slot := by
        change j.val < slot.val
        change ¬ slot.val < i.val at hi
        omega
      cases h
      simpa only [ite_eq_left hjlt] using hr

private theorem copy_cell_byte (width target pos k : I32) (cell page after : Pion.Bytes) (j : Nat)
    (h : apply_insert_loop1 width target cell pos page = ok (k, after))
    (hp : 0 ≤ pos.val) (ht : 0 ≤ target.val) (hw : target.val + width.val ≤ 65536)
    (hj : pos.val ≤ j ∧ (j : Int) < width.val) :
    after.val[target.val.toNat + j]? = cell.val[j]? := by
  induction n : (width.val - pos.val).toNat using Nat.strong_induction_on generalizing pos page with
  | ind n ih =>
    rw [apply_insert_loop1, loop.eq_1] at h
    simp only [apply_insert_loop1.body] at h
    have hi : pos < width := by change pos.val < width.val; omega
    rw [ite_eq_left hi] at h
    obtain ⟨flow, hb, h⟩ := of_bind_ok h
    obtain ⟨value, hv, hb⟩ := of_bind_ok hb
    obtain ⟨middle, hm, he⟩ := of_bind_ok hb
    simp only [Result.ok.injEq] at he
    subst flow
    let succ := Pion.I32.add pos 1#i32
    have hsucc : succ.val = pos.val + 1 := add_one_value _ hp (by omega)
    have hrec : apply_insert_loop1 width target cell succ middle = ok (k, after) := h
    by_cases hsame : j = pos.val.toNat
    · obtain ⟨hset, hlo, hhi⟩ := bytes_set_model hm
      have hoff := add_i32 target pos (by omega) (by omega)
      have heq : target.val.toNat + j = (Pion.I32.add target pos).val.toNat := by omega
      have hf := copy_frame _ _ _ _ _ _ _ (target.val.toNat + j) hrec (by omega)
        ht hw (Or.inl (by omega))
      rw [hf, heq, hset, List.getElem?_set_self (by omega), hsame, (byte_lookup_of_get hv).2]
    · exact ih (width.val - succ.val).toNat (by omega) succ middle hrec
        (by omega) ⟨by omega, hj.2⟩ rfl

structure PageExtent where
  start : I32
  size : I32

def PageExtent.stop (a : PageExtent) : Int := a.start.val + a.size.val

def ExtentsSeparate (a b : PageExtent) : Prop :=
  a.stop ≤ b.start.val ∨ b.stop ≤ a.start.val

/-- Freeblocks are in read order, with room between adjacent freeblocks for
    a cell. The lower bound only increases along the chain. -/
inductive FreeOrder (usable : Int) : Int → List PageExtent → Prop
  | empty (lo : Int) : FreeOrder usable lo []
  | cons {lo : Int} {block : PageExtent} {rest : List PageExtent}
      (hstart : lo ≤ block.start.val) (hsize : 4 ≤ block.size.val) (hend : block.stop ≤ usable)
      (tail : FreeOrder usable (block.stop + 4) rest) :
      FreeOrder usable lo (block :: rest)

def firstFree : List PageExtent → I32
  | [] => 0#i32
  | b :: _ => b.start

def freeWords (link : I32) : List PageExtent → List (I32 × I32)
  | [] => [(link, 0#i32)]
  | b :: rest => (link, b.start) :: (Pion.I32.add b.start 2#i32, b.size) ::
      freeWords b.start rest

def ReadsWords (page : Pion.Bytes) (words : List (I32 × I32)) : Prop :=
  ∀ item ∈ words, read_be16 page item.1 = ok item.2

private theorem free_head {page : Pion.Bytes} {link : I32} {blocks : List PageExtent}
    (h : ReadsWords page (freeWords link blocks)) :
    read_be16 page link = ok (firstFree blocks) := by
  exact h (link, firstFree blocks) (by cases blocks <;> simp [freeWords, firstFree])

private theorem free_tail {page : Pion.Bytes} {link : I32} {b : PageExtent} {rest : List PageExtent}
    (h : ReadsWords page (freeWords link (b :: rest))) :
    ReadsWords page (freeWords b.start rest) := by
  intro item hi
  exact h item (List.mem_cons_of_mem _ (List.mem_cons_of_mem _ hi))

/-- A freeblock allocation retains the prefix and suffix. It either writes
    the selected block's residual size or bypasses exactly that block. -/
inductive FreeAllocation (width : I32) (fragments : Int) :
    I32 → List PageExtent → I32 → FreeSpaceEdit → List PageExtent → Int → Prop
  | shrink {link target remainder : I32} {b : PageExtent} {rest : List PageExtent}
      (hsize : remainder.val = b.size.val - width.val) (hmin : 4 ≤ remainder.val)
      (htarget : target.val = b.start.val + remainder.val) :
      FreeAllocation width fragments link (b :: rest) target (.ShrinkBlock b.start remainder)
        (⟨b.start, remainder⟩ :: rest) fragments
  | unlink {link newFragments : I32} {b : PageExtent} {rest : List PageExtent}
      (hsize : 0 ≤ b.size.val - width.val ∧ b.size.val - width.val < 4)
      (hfrag : newFragments.val = fragments + b.size.val - width.val)
      (hmax : newFragments.val ≤ 60) :
      FreeAllocation width fragments link (b :: rest) b.start
        (.UnlinkBlock link (firstFree rest) newFragments) rest newFragments.val
  | keep {link target : I32} {b : PageExtent} {before after : List PageExtent} {edit : FreeSpaceEdit}
      {newFragments : Int}
      (allocation : FreeAllocation width fragments b.start before target edit after newFragments) :
      FreeAllocation width fragments link (b :: before) target edit (b :: after) newFragments

private theorem find_freeblock_selects (page occupied : Pion.Bytes)
    (width fragments usable top : I32) {lo : Int} {blocks : List PageExtent}
    (hw : 4 ≤ width.val) (hw' : width.val ≤ 65536)
    (hf : 0 ≤ fragments.val) (hf' : fragments.val ≤ 60) (hlo : 0 < lo) (hu : usable.val ≤ 65536)
    (order : FreeOrder usable.val lo blocks)
    {link target : I32} {edit : FreeSpaceEdit} (reads : ReadsWords page (freeWords link blocks))
    (h : find_freeblock_loop0 page width fragments usable occupied top (firstFree blocks) link =
      ok (.inl (some (target, edit)))) :
    ∃ remaining newFragments, FreeAllocation width fragments.val link blocks target edit remaining newFragments := by
  induction order generalizing link with
  | empty =>
    rw [find_freeblock_loop0, loop.eq_1] at h
    simp [firstFree, find_freeblock_loop0.body] at h
  | @cons lo b rest hb hs hend tail ih =>
    have hnext := free_head (free_tail reads)
    have hsize := reads (Pion.I32.add b.start 2#i32, b.size) (by simp [freeWords])
    have hpos : 0 < b.start.val := by omega
    have hsum : b.start.val + b.size.val ≤ usable.val := hend
    have hne : b.start ≠ 0#i32 := by
      intro he
      rw [he] at hpos
      exact (by decide : ¬ 0 < (0#i32 : I32).val) hpos
    let remainder := Pion.I32.sub b.size width
    have remVal : remainder.val = b.size.val - width.val := i32_sub _ _ (by omega) (by omega)
    rw [find_freeblock_loop0, loop.eq_1] at h
    simp only [firstFree, find_freeblock_loop0.body, ite_eq_left hne, hnext, hsize, bind_ok] at h
    by_cases hsplit : remainder ≥ 4#i32
    · change Pion.I32.sub b.size width ≥ 4#i32 at hsplit
      rw [ite_eq_left hsplit, bind_ok] at h
      simp only [Result.ok.injEq, Sum.inl.injEq, Option.some.injEq, Prod.mk.injEq] at h
      obtain ⟨ht, he⟩ := h
      subst target edit
      change 4 ≤ remainder.val at hsplit
      exact ⟨_, _, .shrink remVal hsplit (add_i32 b.start remainder (by omega) (by omega))⟩
    · change ¬ Pion.I32.sub b.size width ≥ 4#i32 at hsplit
      rw [ite_eq_right hsplit] at h
      obtain ⟨flow, hbody, h⟩ := of_bind_ok h
      obtain ⟨selection, hsel, hflow⟩ := of_bind_ok hbody
      cases selection with
      | inr u =>
        cases u
        simp only [Result.ok.injEq] at hflow
        subst flow
        obtain ⟨remaining, nfrags, hr⟩ := ih (by dsimp [PageExtent.stop]; omega)
          (free_tail reads) h
        exact ⟨b :: remaining, nfrags, .keep hr⟩
      | inl chosen =>
        simp only [Result.ok.injEq] at hflow
        subst flow
        simp only [Result.ok.injEq, Sum.inl.injEq] at h
        subst chosen
        split at hsel
        · rename_i hrem
          simp only [Bool.and_eq_true, decide_eq_true_eq] at hrem
          have hrem0 : 0 ≤ remainder.val := hrem.1
          change ¬ 4 ≤ remainder.val at hsplit
          let newFragments := Pion.I32.add fragments remainder
          have hfrags : newFragments.val = fragments.val + remainder.val :=
            add_i32 _ _ (by omega) (by omega)
          have hmax : newFragments.val ≤ 60 := hrem.2
          obtain ⟨_, _, hsel⟩ := of_bind_ok hsel
          split at hsel
          · simp only [Result.ok.injEq, Sum.inl.injEq, Option.some.injEq, Prod.mk.injEq] at hsel
            obtain ⟨ht, he⟩ := hsel
            subst target edit
            exact ⟨_, _, .unlink (newFragments := newFragments) (by omega) (by omega) hmax⟩
          · simp at hsel
        · simp at hsel

private theorem free_lower {hi lo lo' : Int} {blocks : List PageExtent}
    (h : FreeOrder hi lo blocks) (hl : lo' ≤ lo) : FreeOrder hi lo' blocks := by
  cases h with
  | empty => exact .empty _
  | cons ha hb hc hd => exact .cons (hl.trans ha) hb hc hd

private theorem free_bounds {hi lo : Int} {blocks : List PageExtent}
    (h : FreeOrder hi lo blocks) {block : PageExtent} (hm : block ∈ blocks) :
    lo ≤ block.start.val ∧ 4 ≤ block.size.val ∧ block.stop ≤ hi := by
  induction h with
  | empty => simp at hm
  | @cons lo a rest hlo hsize hend tail ih =>
    rcases List.mem_cons.mp hm with rfl | hr
    · exact ⟨hlo, hsize, hend⟩
    · obtain ⟨ha, hb, hc⟩ := ih hr
      change a.start.val + a.size.val + 4 ≤ block.start.val at ha
      exact ⟨by omega, hb, hc⟩

private def insideExtent (small large : PageExtent) : Prop :=
  large.start.val ≤ small.start.val ∧ small.stop ≤ large.stop

private def totalExtentBytes : List PageExtent → Int
  | [] => 0
  | a :: rest => a.size.val + totalExtentBytes rest

private theorem allocation_shape {width target link : I32} {frags newFrags lo hi : Int}
    {before after : List PageExtent} {edit : FreeSpaceEdit}
    (allocation : FreeAllocation width frags link before target edit after newFrags)
    (order : FreeOrder hi lo before) (hw : 4 ≤ width.val) (hf : 0 ≤ frags ∧ frags ≤ 60) :
    FreeOrder hi lo after ∧ lo ≤ target.val ∧
      (∀ a ∈ after, ∃ b ∈ before, insideExtent a b) ∧
      (∀ a ∈ after, ExtentsSeparate a ⟨target, width⟩) ∧
      totalExtentBytes after + width.val + newFrags = totalExtentBytes before + frags ∧
      0 ≤ newFrags ∧ newFrags ≤ 60 := by
  induction allocation generalizing lo with
  | @shrink link target remainder b rest hsize hmin htarget =>
    cases order with
    | cons hlo hwidth hhi tail =>
      have hr : remainder.val ≤ b.size.val := by omega
      have hend : (PageExtent.mk b.start remainder).stop ≤ b.stop := by
        change b.start.val + remainder.val ≤ b.start.val + b.size.val
        omega
      have hn : FreeOrder hi lo (⟨b.start, remainder⟩ :: rest) :=
        .cons hlo hmin (hend.trans hhi) (free_lower tail (by omega))
      refine ⟨hn, by omega, ?_, ?_, ?_, hf⟩
      · intro a ha
        rcases List.mem_cons.mp ha with rfl | hrest
        · exact ⟨b, List.mem_cons_self, le_rfl, hend⟩
        · exact ⟨a, List.mem_cons_of_mem _ hrest, le_rfl, le_rfl⟩
      · intro a ha
        rcases List.mem_cons.mp ha with rfl | hrest
        · exact Or.inl (by change b.start.val + remainder.val ≤ target.val; omega)
        · have h := (free_bounds tail hrest).1
          exact Or.inr (by
            change target.val + width.val ≤ a.start.val
            dsimp [PageExtent.stop] at h
            omega)
      · simp only [totalExtentBytes]
        omega
  | @unlink link newFragments b rest hsize hfrag hmax =>
    cases order with
    | cons hlo hwidth hhi tail =>
      refine ⟨free_lower tail (by dsimp [PageExtent.stop]; omega), hlo, ?_, ?_, ?_, by omega, hmax⟩
      · intro a ha
        exact ⟨a, List.mem_cons_of_mem _ ha, le_rfl, le_rfl⟩
      · intro a ha
        have hlo' := (free_bounds tail ha).1
        exact Or.inr (by
          change b.start.val + width.val ≤ a.start.val
          dsimp [PageExtent.stop] at hlo'
          omega)
      · simp only [totalExtentBytes]
        omega
  | @keep link target b before after edit newFragments allocation ih =>
    cases order with
    | cons hlo hwidth hhi tail =>
      obtain ⟨ho, ht, hsub, hsep, htotal, hnf⟩ := ih tail
      refine ⟨.cons hlo hwidth hhi ho, by dsimp [PageExtent.stop] at ht; omega, ?_, ?_, ?_, hnf⟩
      · intro a ha
        rcases List.mem_cons.mp ha with rfl | hr
        · exact ⟨a, List.mem_cons_self, le_rfl, le_rfl⟩
        · obtain ⟨b, hb, hs⟩ := hsub a hr
          exact ⟨b, List.mem_cons_of_mem _ hb, hs⟩
      · intro a ha
        rcases List.mem_cons.mp ha with rfl | hr
        · exact Or.inl (by change a.stop ≤ target.val; omega)
        · exact hsep a hr
      · simp only [totalExtentBytes]
        omega

private def editedWord : FreeSpaceEdit → Option (I32 × I32)
  | .LowerTop => none
  | .ShrinkBlock block remainder => some (Pion.I32.add block 2#i32, remainder)
  | .UnlinkBlock link following _ => some (link, following)

private theorem allocation_words {width target link : I32} {frags newFrags : Int}
    {before after : List PageExtent} {edit : FreeSpaceEdit}
    (h : FreeAllocation width frags link before target edit after newFrags) :
    ∃ changed, editedWord edit = some changed ∧ changed ∈ freeWords link after ∧
      ∀ item ∈ freeWords link after, item = changed ∨ item ∈ freeWords link before := by
  induction h with
  | shrink =>
    refine ⟨_, rfl, by simp [freeWords], ?_⟩
    intro item hi
    simp only [freeWords, List.mem_cons] at hi ⊢
    rcases hi with h | h | h
    · exact Or.inr (Or.inl h)
    · exact Or.inl h
    · exact Or.inr (Or.inr (Or.inr h))
  | @unlink link newFragments b rest hs hf hm =>
    refine ⟨(link, firstFree rest), rfl, ?_, ?_⟩
    · cases rest <;> simp [firstFree, freeWords]
    · intro item hi
      cases rest with
      | nil =>
        simp only [freeWords, firstFree, List.mem_singleton] at hi ⊢
        exact Or.inl hi
      | cons c tail =>
        simp only [freeWords, firstFree, List.mem_cons] at hi ⊢
        rcases hi with h | h | h
        · exact Or.inl h
        · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inl h))))
        · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr h))))
  | keep _ ih =>
    obtain ⟨changed, he, hm, hh⟩ := ih
    refine ⟨changed, he, List.mem_cons_of_mem _ (List.mem_cons_of_mem _ hm), ?_⟩
    intro item hi
    rcases List.mem_cons.mp hi with ha | hi
    · exact Or.inr (List.mem_cons.mpr (Or.inl ha))
    rcases List.mem_cons.mp hi with hb | hi
    · exact Or.inr (List.mem_cons_of_mem _ (List.mem_cons.mpr (Or.inl hb)))
    exact (hh item hi).imp_right fun ht => List.mem_cons_of_mem _ (List.mem_cons_of_mem _ ht)

private theorem free_word_location {hi lo : Int} {blocks : List PageExtent} {link : I32}
    (h : FreeOrder hi lo blocks) (hlo : 0 ≤ lo) (hhi : hi ≤ 65536)
    {item : I32 × I32} (hm : item ∈ freeWords link blocks) :
    item.1 = link ∨ ∃ block ∈ blocks,
      block.start.val ≤ item.1.val ∧ item.1.val + 2 ≤ block.stop := by
  induction h generalizing link with
  | empty =>
    simp only [freeWords, List.mem_singleton] at hm
    exact Or.inl (congrArg Prod.fst hm)
  | @cons lo block rest hb hs hend tail ih =>
    have hu : block.start.val + block.size.val ≤ hi := hend
    simp only [freeWords, List.mem_cons] at hm
    rcases hm with hm | hm | hm
    · exact Or.inl (congrArg Prod.fst hm)
    · subst item
      have ha : (Pion.I32.add block.start 2#i32).val = block.start.val + 2 :=
        add_i32 _ _ (by change 0 ≤ block.start.val + 2; omega)
          (by change block.start.val + 2 ≤ _; omega)
      exact Or.inr ⟨block, List.mem_cons_self, by change block.start.val ≤ (Pion.I32.add block.start 2#i32).val; omega,
        by change (Pion.I32.add block.start 2#i32).val + 2 ≤ block.start.val + block.size.val; omega⟩
    · rcases ih (link := block.start) (by change 0 ≤ block.start.val + block.size.val + 4; omega) hm with
        he | ⟨b, hmem, ha, hz⟩
      · exact Or.inr ⟨block, List.mem_cons_self, by rw [he],
          by rw [he]; change block.start.val + 2 ≤ block.start.val + block.size.val; omega⟩
      · exact Or.inr ⟨b, List.mem_cons_of_mem _ hmem, ha, hz⟩

private def WordSeparate (a b : I32) : Prop :=
  a.val + 2 ≤ b.val ∨ b.val + 2 ≤ a.val

private theorem free_words_apart {hi lo : Int} {blocks : List PageExtent} {link : I32}
    (h : FreeOrder hi lo blocks) (hlo : 0 ≤ lo) (hhi : hi ≤ 65536)
    (hlink : link.val + 2 ≤ lo) :
    ∀ a ∈ freeWords link blocks, ∀ b ∈ freeWords link blocks,
      a ≠ b → WordSeparate a.1 b.1 := by
  induction h generalizing link with
  | empty =>
    intro a ha b hb hne
    simp only [freeWords, List.mem_singleton] at ha hb
    exact (hne (ha.trans hb.symm)).elim
  | @cons lo block rest hb hs hend tail ih =>
    have hu : block.start.val + block.size.val ≤ hi := hend
    have hn : 0 ≤ block.stop + 4 := by change 0 ≤ block.start.val + block.size.val + 4; omega
    have ha2 : (Pion.I32.add block.start 2#i32).val = block.start.val + 2 :=
      add_i32 _ _ (by change 0 ≤ block.start.val + 2; omega)
        (by change block.start.val + 2 ≤ _; omega)
    have rootApart (item : I32 × I32) (hm : item ∈ freeWords block.start rest) :
        link.val + 2 ≤ item.1.val := by
      rcases free_word_location tail hn hhi hm with hh | ⟨b, hm, hmin, _⟩
      · rw [hh]; omega
      · have hh := (free_bounds tail hm).1
        change block.start.val + block.size.val + 4 ≤ b.start.val at hh
        omega
    have sizeApart (item : I32 × I32) (hm : item ∈ freeWords block.start rest) :
        WordSeparate (Pion.I32.add block.start 2#i32) item.1 := by
      rcases free_word_location tail hn hhi hm with hh | ⟨b, hm, hmin, _⟩
      · exact Or.inr (by rw [hh, ha2])
      · have hh := (free_bounds tail hm).1
        change block.start.val + block.size.val + 4 ≤ b.start.val at hh
        exact Or.inl (by omega)
    intro a ha b hb' hne
    simp only [freeWords, List.mem_cons] at ha hb'
    rcases ha with ha | ha | ha <;> rcases hb' with hb' | hb' | hb'
    · exact (hne (ha.trans hb'.symm)).elim
    · subst a b
      exact Or.inl (show link.val + 2 ≤ (Pion.I32.add block.start 2#i32).val by omega)
    · subst a
      exact Or.inl (rootApart b hb')
    · subst a b
      exact Or.inr (show link.val + 2 ≤ (Pion.I32.add block.start 2#i32).val by omega)
    · exact (hne (ha.trans hb'.symm)).elim
    · subst a
      exact sizeApart b hb'
    · subst b
      exact Or.inr (rootApart a ha)
    · subst b
      exact (sizeApart a ha).symm
    · exact ih hn (by change block.start.val + 2 ≤ block.start.val + block.size.val + 4; omega)
        a ha b hb' hne

private structure InsertWrites (page out cell : Pion.Bytes) (header : I32)
    (plan : InsertPlan) (slot width : I32) where
  edited : Pion.Bytes
  shifted : Pion.Bytes
  copied : Pion.Bytes
  slotted : Pion.Bytes
  topped : Pion.Bytes
  editWrites : match plan.edit with
    | .LowerTop => edited = page
    | .ShrinkBlock block r => write_be16 page (Pion.I32.add block 2#i32) r = ok edited
    | .UnlinkBlock link next fragments => ∃ intermediate,
        write_be16 page link next = ok intermediate ∧
        intermediate.set (Pion.I32.add header 7#i32) (Pion.I32.to_byte fragments) = ok edited
  shiftedEq : ∃ k, apply_insert_loop0 slot plan.pointers plan.count edited = ok (k, shifted)
  copiedEq : ∃ k, apply_insert_loop1 width plan.target cell 0#i32 shifted = ok (k, copied)
  slotEq : write_be16 copied (slotAddress plan.pointers slot) plan.target = ok slotted
  topEq : write_be16 slotted (Pion.I32.add header 5#i32) plan.top = ok topped
  countEq : write_be16 topped (Pion.I32.add header 3#i32) (Pion.I32.add plan.count 1#i32) = ok out

private theorem insert_writes {page out cell : Pion.Bytes} {header : I32} {plan : InsertPlan}
    {slot width : I32} (hw : cell.length = ok width)
    (ha : apply_insert page header plan slot cell = ok out) :
    Nonempty (InsertWrites page out cell header plan slot width) := by
  unfold apply_insert at ha
  obtain ⟨edited, he, ha⟩ := of_bind_ok ha
  obtain ⟨⟨shiftEnd, shifted⟩, hs, ha⟩ := of_bind_ok ha
  simp only [hw, bind_ok] at ha
  obtain ⟨⟨copyEnd, copied⟩, hc, ha⟩ := of_bind_ok ha
  obtain ⟨slotted, hslot, ha⟩ := of_bind_ok ha
  obtain ⟨topped, htop, ha⟩ := of_bind_ok ha
  obtain ⟨_, hcount, ha⟩ := of_bind_ok ha
  simp only [Result.ok.injEq] at ha
  subst out
  refine ⟨⟨edited, shifted, copied, slotted, topped, ?_, ⟨shiftEnd, hs⟩, ⟨copyEnd, hc⟩,
    hslot, htop, hcount⟩⟩
  cases hEdit : plan.edit <;> rw [hEdit] at he
  case LowerTop => exact ((Result.ok.injEq ..).mp he).symm
  case ShrinkBlock =>
    obtain ⟨_, hx, hr⟩ := of_bind_ok he
    simp only [Result.ok.injEq] at hr
    rw [hr] at hx
    exact hx
  case UnlinkBlock =>
    obtain ⟨_, hx, hr⟩ := of_bind_ok he
    obtain ⟨_, hy, hj⟩ := of_bind_ok hr
    simp only [Result.ok.injEq] at hj
    rw [hj] at hy
    exact ⟨_, hx, hy⟩

private theorem final_write_frame {page out cell : Pion.Bytes} {header : I32} {plan : InsertPlan}
    {slot width : I32} (w : InsertWrites page out cell header plan slot width) {j : Nat}
    (hslot : OutsideWord j (slotAddress plan.pointers slot))
    (htop : OutsideWord j (Pion.I32.add header 5#i32))
    (hcount : OutsideWord j (Pion.I32.add header 3#i32)) :
    out.val[j]? = w.copied.val[j]? :=
  (write_frame w.countEq hcount.1 hcount.2).trans
    ((write_frame w.topEq htop.1 htop.2).trans (write_frame w.slotEq hslot.1 hslot.2))

private theorem edit_byte_frame {page out cell : Pion.Bytes} {header : I32} {plan : InsertPlan}
    {slot width : I32} (w : InsertWrites page out cell header plan slot width) {j : Nat}
    (h : OutsideFreeSpaceEdit j header plan.edit) : w.edited.val[j]? = page.val[j]? := by
  have edit := w.editWrites
  cases he : plan.edit <;> rw [he] at h edit
  case LowerTop => rw [edit]
  case ShrinkBlock => exact write_frame edit h.1 h.2
  case UnlinkBlock =>
    obtain ⟨_, hw, hs⟩ := edit
    exact (set_frame hs h.2).trans (write_frame hw h.1.1 h.1.2)

private theorem edited_read {page out cell : Pion.Bytes} {header : I32} {plan : InsertPlan}
    {slot width : I32} (w : InsertWrites page out cell header plan slot width) {item : I32 × I32}
    (h : editedWord plan.edit = some item)
    (hi : item.1.val < 2147483647) (hv : 0 ≤ item.2.val ∧ item.2.val < 65536)
    (hn : let frag := Pion.I32.add header 7#i32
      frag.val.toNat ≠ item.1.val.toNat ∧
      frag.val.toNat ≠ (Pion.I32.add item.1 1#i32).val.toNat) :
    read_be16 w.edited item.1 = ok item.2 := by
  have edit := w.editWrites
  cases he : plan.edit <;> rw [he] at h edit
  case LowerTop => cases h
  case ShrinkBlock =>
    simp only [editedWord, Option.some.injEq] at h
    subst item
    exact write_read_word edit hv.1 hv.2 hi
  case UnlinkBlock =>
    simp only [editedWord, Option.some.injEq] at h
    subst item
    obtain ⟨_, hw, hs⟩ := edit
    have hr := write_read_word hw hv.1 hv.2 hi
    apply read_word_by_bytes hr
    intro j hj
    rcases hj with h | h <;> subst j
    · exact set_frame hs hn.1.symm
    · exact set_frame hs hn.2.symm

private theorem set_byte_read {page after : Pion.Bytes} {i : I32} {b : U8}
    (h : page.set i b = ok after) : after.get i = ok b := by
  obtain ⟨he, hp, hn⟩ := bytes_set_model h
  apply byte_get_of_lookup hp
  rw [he, List.getElem?_set_self (by omega)]

private theorem outside_word_at {j : Nat} {i : I32}
    (hi : 0 ≤ i.val) (hmax : i.val < 2147483647)
    (h : (j : Int) < i.val ∨ i.val + 2 ≤ j) : OutsideWord j i := by
  have h1 := add_one_value i hi hmax
  exact ⟨by omega, by omega⟩

private theorem finish_byte_frame {page out cell : Pion.Bytes} {header : I32} {plan : InsertPlan}
    {slot width : I32} (w : InsertWrites page out cell header plan slot width) (j : Nat)
    (hh : header.val = 0 ∨ header.val = 100) (hs : 0 ≤ slot.val ∧ slot.val ≤ plan.count.val)
    (hptr : 0 ≤ plan.pointers.val) (hpend : plan.pointers.val + 2 * (plan.count.val + 1) ≤ plan.top.val)
    (ht : plan.top.val ≤ plan.target.val) (hend : plan.target.val + width.val ≤ 65536) (hw : 4 ≤ width.val)
    (hjh : (j : Int) < header.val + 3 ∨ header.val + 7 ≤ j)
    (hjp : (j : Int) < plan.pointers.val ∨ plan.pointers.val + 2 * (plan.count.val + 1) ≤ j)
    (hjc : (j : Int) < plan.target.val ∨ plan.target.val + width.val ≤ j) :
    out.val[j]? = w.edited.val[j]? := by
  have hso := slot_address_value plan.pointers slot hptr hs.1 (by omega)
  have hco : (Pion.I32.add header 3#i32).val = header.val + 3 :=
    add_i32 _ _ (by change 0 ≤ header.val + 3; omega) (by change header.val + 3 ≤ _; omega)
  have hto : (Pion.I32.add header 5#i32).val = header.val + 5 :=
    add_i32 _ _ (by change 0 ≤ header.val + 5; omega) (by change header.val + 5 ≤ _; omega)
  obtain ⟨_, hcopy⟩ := w.copiedEq
  obtain ⟨_, hshift⟩ := w.shiftedEq
  exact (final_write_frame w
    (outside_word_at (by omega) (by omega) (by omega))
    (outside_word_at (by omega) (by omega) (by omega))
    (outside_word_at (by omega) (by omega) (by omega))).trans
    ((copy_frame _ _ _ _ _ _ _ j hcopy (by decide) (by omega) hend
      (by change (j : Int) < plan.target.val + 0 ∨ _; omega)).trans
      (shift_frame _ _ _ _ _ _ j hshift hs.1 hptr (by omega) (by omega)))

private theorem allocation_value_range {width target link : I32} {frags newFrags lo hi : Int}
    {before after : List PageExtent} {edit : FreeSpaceEdit} {word : I32 × I32}
    (h : FreeAllocation width frags link before target edit after newFrags)
    (ho : FreeOrder hi lo before) (hlo : 0 < lo) (hhi : hi ≤ 65536) (hw : 4 ≤ width.val)
    (he : editedWord edit = some word) :
    0 ≤ word.2.val ∧ word.2.val < 65536 := by
  induction h generalizing lo with
  | @shrink link target r b rest hr hmin ht =>
    cases ho with
    | cons hstart hwidth hend tail =>
      have hu : b.start.val + b.size.val ≤ hi := hend
      simp only [editedWord, Option.some.injEq] at he
      subst word
      exact ⟨by change 0 ≤ r.val; omega, by change r.val < 65536; omega⟩
  | @unlink link f b rest hs hf hm =>
    cases ho with
    | cons hstart hwidth hend tail =>
      simp only [editedWord, Option.some.injEq] at he
      subst word
      cases tail with
      | empty => change 0 ≤ (0 : Int) ∧ 0 < 65536; decide
      | @cons lo' c right hc hsize hu tail =>
        have hu' : c.start.val + c.size.val ≤ hi := hu
        change b.start.val + b.size.val + 4 ≤ c.start.val at hc
        exact ⟨by change 0 ≤ c.start.val; omega, by change c.start.val < 65536; omega⟩
  | keep _ ih =>
    cases ho with
    | cons hstart hwidth hend tail =>
      exact ih tail (by dsimp [PageExtent.stop]; omega) he

def ReadsSlots (page : Pion.Bytes) (ptr : I32) (cells : List PageExtent) : Prop :=
  ∀ (index : I32) (entry : PageExtent), 0 ≤ index.val → cells[index.val.toNat]? = some entry →
    read_be16 page (slotAddress ptr index) = ok entry.start

/-- The caller supplies a decoded input page and lengths in its slot order.
    Freeblocks and cells are disjoint, and fragments are the remaining usable
    bytes in the cell-content area. -/
structure SlottedInput (page : Pion.Bytes) (layout : PageLayout) (lengths : Pion.Array I32) where
  cells : List PageExtent
  blocks : List PageExtent
  kind : U8
  headerSize : I32
  count : I32
  topWord : I32
  fragments : U8
  headerKind : page.get layout.header = ok kind
  sizeRead : btree_header_size (Pion.U8.to_int kind) = ok headerSize
  countRead : read_be16 page (Pion.I32.add layout.header 3#i32) = ok count
  countLength : count.val = cells.length
  lengthsRead : lengths.val = cells.map PageExtent.size
  topRead : read_be16 page (Pion.I32.add layout.header 5#i32) = ok topWord
  fragmentRead : page.get (Pion.I32.add layout.header 7#i32) = ok fragments
  slots : ReadsSlots page (Pion.I32.add layout.header headerSize) cells
  space : FreeOrder layout.usable.val
    (if topWord = 0#i32 then 65536#i32 else topWord).val blocks
  blockWords : ReadsWords page (freeWords (Pion.I32.add layout.header 1#i32) blocks)
  cellsFit : ∀ cell ∈ cells,
    (if topWord = 0#i32 then 65536#i32 else topWord).val ≤ cell.start.val ∧
      4 ≤ cell.size.val ∧ cell.stop ≤ layout.usable.val
  noOverlap : ∀ cell ∈ cells, ∀ block ∈ blocks, ExtentsSeparate cell block
  fragmentsCount : (fragments.val : Int) + totalExtentBytes cells + totalExtentBytes blocks =
    layout.usable.val - (if topWord = 0#i32 then 65536#i32 else topWord).val
  fragmentsBound : fragments.val ≤ 60

private theorem sum_insert_extent (value : PageExtent) (xs : List PageExtent) (index : Nat)
    (hi : index ≤ xs.length) :
    totalExtentBytes (xs.insertIdx index value) = totalExtentBytes xs + value.size.val := by
  induction xs generalizing index with
  | nil =>
    have h : index = 0 := by simp at hi; exact hi
    subst index
    simp [totalExtentBytes]
  | cons x xs ih =>
    cases index with
    | zero => simp [totalExtentBytes]; omega
    | succ k =>
      simp only [List.insertIdx_succ_cons, totalExtentBytes]
      rw [ih k (by simpa using hi)]
      omega

private theorem map_insert_extent (value : PageExtent) (xs : List PageExtent) (index : Nat) :
    (xs.insertIdx index value).map PageExtent.size =
      (xs.map PageExtent.size).insertIdx index value.size := by
  induction xs generalizing index with
  | nil => cases index <;> rfl
  | cons x xs ih =>
    cases index with
    | zero => rfl
    | succ k => simp only [List.insertIdx_succ_cons, List.map_cons, ih]

private theorem inserted_mem {a newCell : PageExtent} {before : List PageExtent} {index : Nat}
    (h : a ∈ before.insertIdx index newCell) : a = newCell ∨ a ∈ before := by
  induction before generalizing index with
  | nil =>
    cases index with
    | zero => exact Or.inl (List.mem_singleton.mp h)
    | succ i => simp at h
  | cons b before ih =>
    cases index with
    | zero => exact List.mem_cons.mp h
    | succ k =>
      rcases List.mem_cons.mp h with rfl | hr
      · exact Or.inr List.mem_cons_self
      · exact (ih hr).imp_right (List.mem_cons_of_mem b)

private def fragmentAfter (old : U8) : FreeSpaceEdit → U8
  | .UnlinkBlock _ _ fragments => Pion.I32.to_byte fragments
  | _ => old

private theorem allocation_fragments {width target link : I32} {old : U8} {newFrags : Int}
    {before after : List PageExtent} {edit : FreeSpaceEdit}
    (h : FreeAllocation width old.val link before target edit after newFrags)
    (hb : 0 ≤ newFrags ∧ newFrags ≤ 60) :
    ((fragmentAfter old edit).val : Int) = newFrags := by
  induction h with
  | shrink => rfl
  | unlink =>
    rw [fragmentAfter, low_byte_val, Int.emod_eq_of_lt (by omega) (by omega)]
  | keep _ ih => exact ih hb

private structure SpaceOutcome (plan : InsertPlan) (width link : I32) (usable oldTop : Int)
    (old : List PageExtent) (fragments : U8) where
  blocks : List PageExtent
  order : FreeOrder usable plan.top.val blocks
  subset : ∀ a ∈ blocks, ∃ b ∈ old, insideExtent a b
  separate : ∀ a ∈ blocks, ExtentsSeparate a ⟨plan.target, width⟩
  accounting : totalExtentBytes blocks + width.val + (fragmentAfter fragments plan.edit).val + plan.top.val =
    totalExtentBytes old + fragments.val + oldTop
  bound : (fragmentAfter fragments plan.edit).val ≤ 60
  allocation : (plan.edit = .LowerTop ∧ blocks = old) ∨
    FreeAllocation width fragments.val link old plan.target plan.edit blocks
      (fragmentAfter fragments plan.edit).val
  words : ∀ item ∈ freeWords link blocks, editedWord plan.edit = some item ∨ item ∈ freeWords link old
  edited : ∀ item, editedWord plan.edit = some item →
    item ∈ freeWords link blocks ∧ 0 ≤ item.2.val ∧ item.2.val < 65536

private theorem space_outcome {page : Pion.Bytes} {plan : InsertPlan}
    {layout : PageLayout} {width oldTop : I32} {old : List PageExtent} {fragments : U8}
    (headAddr : I32) (hr : ReadsWords page (freeWords headAddr old))
    (ho : FreeOrder layout.usable.val oldTop.val old)
    (hw : 4 ≤ width.val) (hwidth : width.val ≤ 65536) (hu : layout.usable.val ≤ 65536)
    (htop0 : 0 < oldTop.val) (htopB : oldTop.val ≤ layout.usable.val)
    (hfrag : fragments.val ≤ 60)
    (hplan : (plan.edit = .LowerTop ∧ plan.top = plan.target ∧ plan.target = Pion.I32.sub oldTop width) ∨
      (plan.top = oldTop ∧ ∃ (occupied : Pion.Bytes) (first : I32), read_be16 page headAddr = ok first ∧
        find_freeblock page width (Pion.U8.to_int fragments) layout.usable occupied oldTop
          first headAddr = ok (some (plan.target, plan.edit)))) :
    Nonempty (SpaceOutcome plan width headAddr layout.usable.val oldTop.val old fragments) := by
  rcases hplan with ⟨he, ht, htarget⟩ | ⟨ht, occupied, first, hfirst, hfind⟩
  · have hsub := i32_sub oldTop width (by omega) (by omega)
    have ht' : plan.top.val = oldTop.val - width.val := by rw [ht, htarget, hsub]
    have hs : plan.target.val + width.val = oldTop.val := by rw [htarget, hsub]; omega
    refine ⟨⟨old, free_lower ho (by omega), ?_, ?_, ?_, ?_, Or.inl ⟨he, rfl⟩, ?_, ?_⟩⟩
    · intro a ha
      exact ⟨a, ha, le_rfl, le_rfl⟩
    · intro a ha
      have hb := (free_bounds ho ha).1
      exact Or.inr (by change plan.target.val + width.val ≤ a.start.val; omega)
    · have hf' : fragmentAfter fragments plan.edit = fragments := by rw [he]; rfl
      rw [hf', ht']
      omega
    · have hf' : fragmentAfter fragments plan.edit = fragments := by rw [he]; rfl
      rw [hf']
      exact hfrag
    · exact fun item hi => Or.inr hi
    · intro item h
      rw [he] at h
      cases h
  · have heq := free_head hr
    rw [hfirst, Result.ok.injEq] at heq
    subst first
    unfold find_freeblock at hfind
    obtain ⟨r, hloop, hresult⟩ := of_bind_ok hfind
    cases r with
    | inr => simp at hresult
    | inl res =>
      simp only [Result.ok.injEq] at hresult
      subst res
      have hfrag' := byte_value fragments
      obtain ⟨blocks, newFrags, halloc⟩ :=
        find_freeblock_selects page occupied width (Pion.U8.to_int fragments) layout.usable oldTop
          hw hwidth (by omega) (by omega) htop0 hu ho hr hloop
      rw [hfrag'] at halloc
      obtain ⟨ho', _, hsub, hsep, hsum, hfbound⟩ := allocation_shape halloc ho hw (by omega : 0 ≤ (fragments.val : Int) ∧ _)
      have hfa := allocation_fragments halloc hfbound
      obtain ⟨changed, he, hmem, hwords⟩ := allocation_words halloc
      refine ⟨⟨blocks, ht ▸ ho', hsub, hsep, ?_, ?_, ?_, ?_, ?_⟩⟩
      · rw [ht, hfa]; omega
      · omega
      · exact Or.inr (hfa.symm ▸ halloc)
      · intro item hm
        rcases hwords item hm with eq | oldMem
        · exact Or.inl (by rw [eq]; exact he)
        · exact Or.inr oldMem
      · intro item hitem
        rw [he, Option.some.injEq] at hitem
        subst item
        exact ⟨hmem, allocation_value_range halloc ho htop0 hu hw he⟩

private theorem outside_edit_of {header : I32} {j : Nat} {edit : FreeSpaceEdit}
    (h : ∀ item, editedWord edit = some item → OutsideWord j item.1)
    (hfrag : j ≠ (Pion.I32.add header 7#i32).val.toNat) :
    OutsideFreeSpaceEdit j header edit := by
  cases edit with
  | LowerTop => trivial
  | ShrinkBlock block r => exact h _ rfl
  | UnlinkBlock link following fragments => exact ⟨h _ rfl, hfrag⟩

private theorem free_word_frame_conditions {plan : InsertPlan} {width header : I32} {j : Nat}
    {blocks : List PageExtent} {hi : Int} {item : I32 × I32}
    (horder : FreeOrder hi plan.top.val blocks) (hhi : hi ≤ 65536)
    (hsep : ∀ block ∈ blocks, ExtentsSeparate block ⟨plan.target, width⟩)
    (hh : header.val = 0 ∨ header.val = 100)
    (hptr : header.val + 8 ≤ plan.pointers.val)
    (hpend : plan.pointers.val + 2 * (plan.count.val + 1) ≤ plan.top.val)
    (hc : 0 ≤ plan.count.val) (ht : plan.top.val ≤ plan.target.val)
    (hm : item ∈ freeWords (Pion.I32.add header 1#i32) blocks)
    (hj : j = item.1.val.toNat ∨ j = (Pion.I32.add item.1 1#i32).val.toNat) :
    (0 ≤ item.1.val ∧ item.1.val + 2 ≤ 65536) ∧
    ((j : Int) < header.val + 3 ∨ header.val + 7 ≤ j) ∧
    ((j : Int) < plan.pointers.val ∨ plan.pointers.val + 2 * (plan.count.val + 1) ≤ j) ∧
    ((j : Int) < plan.target.val ∨ plan.target.val + width.val ≤ j) ∧
    j ≠ (Pion.I32.add header 7#i32).val.toNat := by
  have hlink : (Pion.I32.add header 1#i32).val = header.val + 1 :=
    add_one_value header (by omega) (by omega)
  have hfrag : (Pion.I32.add header 7#i32).val = header.val + 7 :=
    add_i32 _ _ (by change 0 ≤ header.val + 7; omega) (by change header.val + 7 ≤ _; omega)
  rcases free_word_location horder (by omega) hhi hm with hroot | ⟨block, hb, ha, hz⟩
  · have hv : item.1.val = header.val + 1 := by rw [hroot, hlink]
    have hv' := add_one_value item.1 (by omega) (by omega)
    exact ⟨⟨by omega, by omega⟩, Or.inl (by omega), Or.inl (by omega), Or.inl (by omega), by omega⟩
  · obtain ⟨hstart, _, hend⟩ := free_bounds horder hb
    have hs := hsep block hb
    have hv' := add_one_value item.1 (by omega) (by omega)
    change block.stop ≤ plan.target.val ∨ plan.target.val + width.val ≤ block.start.val at hs
    exact ⟨⟨by omega, by omega⟩, Or.inr (by omega), Or.inr (by omega), by omega, by omega⟩

private structure InsertGeometry (layout : PageLayout) (plan : InsertPlan) (slot width : I32) : Prop where
  header : layout.header.val = 0 ∨ layout.header.val = 100
  slotRange : 0 ≤ slot.val ∧ slot.val ≤ plan.count.val
  count : 0 ≤ plan.count.val
  pointerStart : layout.header.val + 8 ≤ plan.pointers.val
  pointerEnd : plan.pointers.val + 2 * (plan.count.val + 1) ≤ plan.top.val
  top : plan.top.val ≤ plan.target.val
  targetEnd : plan.target.val + width.val ≤ layout.usable.val
  usable : layout.usable.val ≤ 65536
  cellSize : 4 ≤ width.val

private theorem header_offsets {header : I32} (hh : header.val = 0 ∨ header.val = 100)
    (d : I32) (hd : 0 ≤ d.val ∧ d.val ≤ 7) :
    (Pion.I32.add header d).val = header.val + d.val :=
  add_i32 _ _ (by omega) (by omega)

private theorem free_words_after_insert {page out cell : Pion.Bytes} {layout : PageLayout}
    {plan : InsertPlan} {slot width : I32} {old : List PageExtent} {oldTop : Int} {frags : U8}
    (w : InsertWrites page out cell layout.header plan slot width)
    (g : InsertGeometry layout plan slot width)
    (space : SpaceOutcome plan width (Pion.I32.add layout.header 1#i32) layout.usable.val oldTop old frags)
    (before : ReadsWords page (freeWords (Pion.I32.add layout.header 1#i32) old)) :
    ReadsWords out (freeWords (Pion.I32.add layout.header 1#i32) space.blocks) := by
  have hh := g.header
  have hp := g.pointerStart
  have hc := g.count
  have he := g.pointerEnd
  have ht := g.top
  have hu := g.usable
  have hl : (Pion.I32.add layout.header 1#i32).val = layout.header.val + 1 :=
    header_offsets hh _ (by decide)
  have hlink : (Pion.I32.add layout.header 1#i32).val + 2 ≤ plan.top.val := by omega
  intro item hi
  have frame := fun j hj =>
    free_word_frame_conditions space.order hu space.separate hh hp he hc ht hi (j := j) hj
  have hrange := (frame item.1.val.toNat (Or.inl rfl)).1
  have fragAt := fun j hj => (frame j hj).2.2.2.2
  apply read_word_by_bytes (before := w.edited)
  · cases hed : editedWord plan.edit with
    | none =>
      rcases space.words item hi with h | h
      · rw [hed] at h; cases h
      apply read_word_by_bytes (before item h)
      intro j hj
      exact edit_byte_frame w (outside_edit_of (fun _ h => by rw [hed] at h; cases h) (fragAt j hj))
    | some changed =>
      by_cases same : item = changed
      · subst changed
        exact edited_read w hed (by omega) (space.edited item hed).2
          ⟨(fragAt _ (Or.inl rfl)).symm, (fragAt _ (Or.inr rfl)).symm⟩
      · have hm := (space.edited changed hed).1
        have hcRange := (free_word_frame_conditions space.order hu space.separate hh hp he hc ht hm
          (j := changed.1.val.toNat) (Or.inl rfl)).1
        have apart := free_words_apart space.order (by omega) hu hlink item hi changed hm same
        have sep := separated_words item.1 changed.1 hrange.1 hcRange.1 (by omega) (by omega) apart
        have hb : item ∈ freeWords (Pion.I32.add layout.header 1#i32) old := by
          rcases space.words item hi with hh | hh
          · rw [hed, Option.some.injEq] at hh
            exact (same hh.symm).elim
          · exact hh
        apply read_word_by_bytes (before item hb)
        intro j hj
        refine edit_byte_frame w (outside_edit_of ?_ (fragAt j hj))
        intro candidate he'
        rw [hed, Option.some.injEq] at he'
        subst candidate
        rcases hj with rfl | rfl
        · exact sep.1
        · exact sep.2
  · intro j hj
    obtain ⟨_, hhj, hpj, hcj, _⟩ := frame j hj
    exact finish_byte_frame w j hh g.slotRange (by omega) he ht (by have := g.targetEnd; omega)
      g.cellSize hhj hpj hcj

private theorem edit_ptr_frame {plan : InsertPlan} {layout : PageLayout} {slot width : I32}
    {old : List PageExtent} {oldTop : Int} {frags : U8} {j : Nat}
    (g : InsertGeometry layout plan slot width)
    (space : SpaceOutcome plan width (Pion.I32.add layout.header 1#i32) layout.usable.val oldTop old frags)
    (hj : plan.pointers.val ≤ j ∧ (j : Int) < plan.top.val) :
    OutsideFreeSpaceEdit j layout.header plan.edit := by
  have hh := g.header
  have hp := g.pointerStart
  have hc := g.count
  have he := g.pointerEnd
  have hu := g.usable
  have hl : (Pion.I32.add layout.header 1#i32).val = layout.header.val + 1 :=
    header_offsets hh _ (by decide)
  have hf : (Pion.I32.add layout.header 7#i32).val = layout.header.val + 7 :=
    header_offsets hh _ (by decide)
  refine outside_edit_of ?_ (by omega)
  intro item hm
  have hin := (space.edited item hm).1
  rcases free_word_location space.order (by omega) hu hin with hroot | ⟨block, hb, ha, hz⟩
  · have hr : item.1.val = layout.header.val + 1 := by rw [hroot, hl]
    exact outside_word_at (by omega) (by omega) (Or.inr (by omega))
  · obtain ⟨hstart, _, hstop⟩ := free_bounds space.order hb
    exact outside_word_at (by omega) (by omega) (Or.inl (by omega))

private theorem fragments_after_insert {page out cell : Pion.Bytes} {layout : PageLayout}
    {plan : InsertPlan} {slot width : I32} {old : List PageExtent} {oldTop : Int} {frags : U8}
    (w : InsertWrites page out cell layout.header plan slot width)
    (g : InsertGeometry layout plan slot width)
    (space : SpaceOutcome plan width (Pion.I32.add layout.header 1#i32) layout.usable.val oldTop old frags)
    (before : page.get (Pion.I32.add layout.header 7#i32) = ok frags) :
    out.get (Pion.I32.add layout.header 7#i32) = ok (fragmentAfter frags plan.edit) := by
  let offset := Pion.I32.add layout.header 7#i32
  have hh := g.header
  have hp := g.pointerStart
  have hc := g.count
  have he := g.pointerEnd
  have ht := g.top
  have hEnd := g.targetEnd
  have hu := g.usable
  have hf : offset.val = layout.header.val + 7 := header_offsets hh _ (by decide)
  have ht' : offset.val < plan.pointers.val := by omega
  have frame := finish_byte_frame w offset.val.toNat hh g.slotRange (by omega)
    he ht (by omega) g.cellSize (Or.inr (by omega)) (Or.inl (by omega)) (Or.inl (by omega))
  apply byte_get_of_lookup (show 0 ≤ offset.val by omega)
  rw [frame]
  have hw := w.editWrites
  cases e : plan.edit with
  | LowerTop =>
    rw [e] at hw
    rw [hw]
    exact (byte_lookup_of_get before).2
  | ShrinkBlock block r =>
    rw [e] at hw
    let item := (Pion.I32.add block 2#i32, r)
    have hmem := (space.edited item (by rw [e]; rfl)).1
    have h := fun j hj =>
      free_word_frame_conditions space.order hu space.separate hh hp he hc ht hmem (j := j) hj
    have h0 := (h _ (Or.inl rfl)).2.2.2.2
    have h1 := (h _ (Or.inr rfl)).2.2.2.2
    exact (write_frame hw h0.symm h1.symm).trans (byte_lookup_of_get before).2
  | UnlinkBlock link following fragments =>
    rw [e] at hw
    obtain ⟨_, _, hs⟩ := hw
    exact (byte_lookup_of_get (set_byte_read hs)).2

private theorem shifted_slot_after_insert {page out cell : Pion.Bytes} {layout : PageLayout}
    {plan : InsertPlan} {slot width i value : I32} {old : List PageExtent} {oldTop : Int} {frags : U8}
    (w : InsertWrites page out cell layout.header plan slot width)
    (g : InsertGeometry layout plan slot width)
    (space : SpaceOutcome plan width (Pion.I32.add layout.header 1#i32) layout.usable.val oldTop old frags)
    (hi : 0 ≤ i.val ∧ i.val < plan.count.val)
    (before : read_be16 page (slotAddress plan.pointers i) = ok value) :
    read_be16 out (slotAddress plan.pointers (if i < slot then i else Pion.I32.add i 1#i32)) =
      ok value := by
  have hh := g.header
  have hp := g.pointerStart
  have hs := g.slotRange
  have he := g.pointerEnd
  have ht := g.top
  have hu := g.usable
  have hw := g.cellSize
  have hEnd := g.targetEnd
  have haddr := slot_address_value plan.pointers i (by omega) hi.1 (by omega)
  have haddr' := add_one_value (slotAddress plan.pointers i) (by omega) (by omega)
  have edited : read_be16 w.edited (slotAddress plan.pointers i) = ok value := by
    apply read_word_by_bytes before
    intro j hj
    exact edit_byte_frame w (edit_ptr_frame g space (by omega))
  obtain ⟨k, hshift⟩ := w.shiftedEq
  have shifted := shift_slot slot plan.pointers plan.count k i value w.edited w.shifted hshift hs.1
    (by omega) (by omega) hi.1 hi.2 edited
  let dst := if i < slot then i else Pion.I32.add i 1#i32
  have hd : 0 ≤ dst.val ∧ dst.val ≤ plan.count.val ∧ dst.val ≠ slot.val := by
    unfold dst
    by_cases h : i < slot
    · rw [ite_eq_left h]
      change i.val < slot.val at h
      omega
    · rw [ite_eq_right h, add_one_value i hi.1 (by omega)]
      change ¬ i.val < slot.val at h
      omega
  let addr := slotAddress plan.pointers dst
  have hv := slot_address_value plan.pointers dst (by omega) hd.1 (by omega)
  have hv' := add_one_value addr (by change 0 ≤ (slotAddress plan.pointers dst).val; omega)
    (by change (slotAddress plan.pointers dst).val < _; omega)
  change addr.val = _ at hv
  let insertedAddr := slotAddress plan.pointers slot
  have hin := slot_address_value plan.pointers slot (by omega) hs.1 (by omega)
  change insertedAddr.val = _ at hin
  have h3 : (Pion.I32.add layout.header 3#i32).val = layout.header.val + 3 :=
    header_offsets hh _ (by decide)
  have h5 : (Pion.I32.add layout.header 5#i32).val = layout.header.val + 5 :=
    header_offsets hh _ (by decide)
  obtain ⟨_, hcopy⟩ := w.copiedEq
  have copied : read_be16 w.copied addr = ok value := by
    apply read_word_by_bytes shifted
    intro j hj
    change j = addr.val.toNat ∨ j = (Pion.I32.add addr 1#i32).val.toNat at hj
    exact copy_frame _ _ _ _ _ _ _ j hcopy (by decide) (by omega) (by omega)
      (Or.inl (by change (j : Int) < plan.target.val + 0; omega))
  have hslotSep := separated_words addr insertedAddr (by omega) (by omega) (by omega)
    (by omega) (by omega)
  have htopSep := separated_words addr (Pion.I32.add layout.header 5#i32) (by omega)
    (by omega) (by omega) (by omega) (Or.inr (by omega))
  have hcountSep := separated_words addr (Pion.I32.add layout.header 3#i32) (by omega)
    (by omega) (by omega) (by omega) (Or.inr (by omega))
  exact read_word_frame
    (read_word_frame (read_word_frame copied w.slotEq hslotSep.1 hslotSep.2)
      w.topEq htopSep.1 htopSep.2) w.countEq hcountSep.1 hcountSep.2

private theorem inserted_bytes_after_insert {page out cell : Pion.Bytes} {layout : PageLayout}
    {plan : InsertPlan} {slot width : I32}
    (w : InsertWrites page out cell layout.header plan slot width)
    (g : InsertGeometry layout plan slot width) (j : Nat) (hj : (j : Int) < width.val) :
    out.val[plan.target.val.toNat + j]? = cell.val[j]? := by
  have hh := g.header
  have hs := g.slotRange
  have hp := g.pointerStart
  have he := g.pointerEnd
  have ht := g.top
  have hw := g.cellSize
  have hu := g.usable
  have hEnd := g.targetEnd
  have hin := slot_address_value plan.pointers slot (by omega) hs.1 (by omega)
  have h3 : (Pion.I32.add layout.header 3#i32).val = layout.header.val + 3 :=
    header_offsets hh _ (by decide)
  have h5 : (Pion.I32.add layout.header 5#i32).val = layout.header.val + 5 :=
    header_offsets hh _ (by decide)
  obtain ⟨_, hcopy⟩ := w.copiedEq
  have hFrame := final_write_frame w (j := plan.target.val.toNat + j)
    (outside_word_at (by omega) (by omega) (Or.inr (by omega)))
    (outside_word_at (by omega) (by omega) (Or.inr (by omega)))
    (outside_word_at (by omega) (by omega) (Or.inr (by omega)))
  exact hFrame.trans (copy_cell_byte _ _ _ _ _ _ _ j hcopy (by decide) (by omega) (by omega)
    ⟨by change 0 ≤ (j : Int); omega, hj⟩)

private theorem updated_slots {page out cell : Pion.Bytes} {layout : PageLayout}
    {plan : InsertPlan} {slot width : I32} {cells old : List PageExtent} {oldTop : Int} {frags : U8}
    (w : InsertWrites page out cell layout.header plan slot width)
    (g : InsertGeometry layout plan slot width)
    (space : SpaceOutcome plan width (Pion.I32.add layout.header 1#i32) layout.usable.val oldTop old frags)
    (hCount : plan.count.val = cells.length)
    (before : ReadsSlots page plan.pointers cells)
    (inserted : read_be16 out (slotAddress plan.pointers slot) = ok plan.target) :
    ReadsSlots out plan.pointers (cells.insertIdx slot.val.toNat ⟨plan.target, width⟩) := by
  intro index entry hidx hentry
  have hslot := g.slotRange
  have hsl : slot.val.toNat ≤ cells.length := by omega
  have hbound : index.val.toNat < (cells.insertIdx slot.val.toNat ⟨plan.target, width⟩).length :=
    (List.getElem?_eq_some_iff.mp hentry).1
  rw [List.length_insertIdx_of_le_length hsl] at hbound
  have hidxBound : index.val ≤ plan.count.val := by omega
  have hCountBound : plan.count.val ≤ 32768 := by
    have := g.pointerStart
    have := g.header
    have := g.pointerEnd
    have := g.top
    have := g.targetEnd
    have := g.usable
    have := g.cellSize
    omega
  rcases lt_trichotomy index.val slot.val with hlt | heq | hgt
  · rw [List.getElem?_insertIdx_of_lt (by omega)] at hentry
    have hr := before index entry hidx hentry
    have hd : index < slot := hlt
    simpa only [ite_eq_left hd] using
      shifted_slot_after_insert w g space ⟨hidx, by omega⟩ hr
  · have hi : index = slot := IScalar.eq_of_val_eq heq
    subst index
    rw [List.getElem?_insertIdx_self, ite_eq_left hsl, Option.some.injEq] at hentry
    subst entry
    exact inserted
  · rw [List.getElem?_insertIdx_of_gt (by omega)] at hentry
    let prev := Pion.I32.sub index 1#i32
    have hprev : prev.val = index.val - 1 :=
      i32_sub _ _ (by change -2147483648 ≤ index.val - 1; omega)
        (by change index.val - 1 ≤ _; omega)
    have hb : prev.val.toNat = index.val.toNat - 1 := by omega
    have hr := before prev entry (by omega) (by rwa [hb])
    have hnot : ¬ prev < slot := by change ¬ prev.val < slot.val; omega
    have hpi : Pion.I32.add prev 1#i32 = index :=
      IScalar.eq_of_val_eq ((add_one_value prev (by omega) (by omega)).trans (by omega))
    simpa only [ite_eq_right hnot, hpi] using
      shifted_slot_after_insert w g space ⟨by omega, by omega⟩ hr

/-- Decoded output of a successful insertion. The chain is read from the
    returned page. The fragment count is the unoccupied byte count in its
    usable cell-content area, after accounting for the updated length list. -/
structure SlottedInsertPost (out cell : Pion.Bytes) (layout : PageLayout)
    (lengths : Pion.Array I32) (oldCells oldBlocks : List PageExtent) (oldFrags : U8)
    (slot : I32) where
  plan : InsertPlan
  width : I32
  entries : List PageExtent
  newLengths : List I32
  blocks : List PageExtent
  count : I32
  fragments : U8
  inputWidth : cell.length = ok width
  countRead : read_be16 out (Pion.I32.add layout.header 3#i32) = ok count
  countMatches : count.val = entries.length
  topRead : read_be16 out (Pion.I32.add layout.header 5#i32) = ok plan.top
  pointerEnd : plan.pointers.val + 2 * count.val ≤ plan.top.val
  entriesInserted : entries = oldCells.insertIdx slot.val.toNat ⟨plan.target, width⟩
  lengthsInserted : newLengths = lengths.val.insertIdx slot.val.toNat width
  lengthsMatch : newLengths = entries.map PageExtent.size
  slots : ReadsSlots out plan.pointers entries
  extents : ∀ entry ∈ entries,
    plan.top.val ≤ entry.start.val ∧ 4 ≤ entry.size.val ∧ entry.stop ≤ layout.usable.val
  insertedBytes : ∀ j : Nat, (j : Int) < width.val →
    out.val[plan.target.val.toNat + j]? = cell.val[j]?
  freeOrder : FreeOrder layout.usable.val plan.top.val blocks
  freeEdit : (plan.edit = .LowerTop ∧ blocks = oldBlocks) ∨
    FreeAllocation width oldFrags.val (Pion.I32.add layout.header 1#i32)
      oldBlocks plan.target plan.edit blocks fragments.val
  freeLinks : ReadsWords out (freeWords (Pion.I32.add layout.header 1#i32) blocks)
  freeSeparate : ∀ entry ∈ entries, ∀ block ∈ blocks, ExtentsSeparate entry block
  fragmentsRead : out.get (Pion.I32.add layout.header 7#i32) = ok fragments
  fragmentsMatch : (fragments.val : Int) + (newLengths.map (fun size => size.val)).sum +
    totalExtentBytes blocks = layout.usable.val - plan.top.val
  fragmentsBound : fragments.val ≤ 60

private theorem total_extent_lengths (entries : List PageExtent) :
    ((entries.map PageExtent.size).map (fun size => size.val)).sum = totalExtentBytes entries := by
  induction entries with
  | nil => rfl
  | cons a entries ih => simp only [List.map_cons, List.sum_cons, totalExtentBytes, ih]

theorem insert_cell_preserves_output
    (page out cell : Pion.Bytes) (layout : PageLayout) (lengths : Pion.Array I32) (slot : I32)
    (input : SlottedInput page layout lengths)
    (hheader : layout.header.val = 0 ∨ layout.header.val = 100)
    (h : insert_cell page layout lengths slot cell = ok (.Ok (), out)) :
    Nonempty (SlottedInsertPost out cell layout lengths input.cells input.blocks input.fragments slot) := by
  obtain ⟨plan, width, hw, hp, hf, ha⟩ := insert_success page out cell layout lengths slot h
  obtain ⟨hold, hslot, hslot', hpstart, ⟨kind, size, hKind, hSize, hPtr⟩, rawTop, hrawTop, hTopHi, hSpace⟩ :=
    plan_origin page layout lengths slot width plan hheader hp
  rw [input.headerKind, Result.ok.injEq] at hKind
  subst kind
  rw [input.sizeRead, Result.ok.injEq] at hSize
  subst size
  rw [input.topRead, Result.ok.injEq] at hrawTop
  subst rawTop
  have hbCount : plan.count.val = input.cells.length := by
    rw [input.countRead, Result.ok.injEq] at hold
    rw [← hold]
    exact input.countLength
  have hslots : ReadsSlots page plan.pointers input.cells := hPtr ▸ input.slots
  let oldTop := if input.topWord = 0#i32 then 65536#i32 else input.topWord
  change oldTop.val ≤ layout.usable.val at hTopHi
  obtain ⟨hwMin, hc, hp0, hpEnd, ht, hEnd, hu⟩ := fit_geometry _ _ _ hf
  let g : InsertGeometry layout plan slot width :=
    ⟨hheader, ⟨hslot, hslot'⟩, hc, hpstart, hpEnd, ht, hEnd, hu, hwMin⟩
  have holdPositive : 0 < oldTop.val := by
    rcases hSpace with ⟨_, ht', htgt⟩ | ⟨ht', _⟩
    · change plan.target = Pion.I32.sub oldTop width at htgt
      have hb : 0 ≤ oldTop.val := by
        have hr := read_word_range input.topRead
        change 0 ≤ (if input.topWord = 0#i32 then 65536#i32 else input.topWord).val
        split
        · decide
        · exact hr.1
      have hs := i32_sub oldTop width (by omega) (by omega)
      have he' : plan.top.val = oldTop.val - width.val := by rw [ht', htgt, hs]
      omega
    · change plan.top = oldTop at ht'
      rw [ht'] at hpEnd
      omega
  have hSpace' :
      (plan.edit = .LowerTop ∧ plan.top = plan.target ∧ plan.target = Pion.I32.sub oldTop width) ∨
      (plan.top = oldTop ∧ ∃ (occupied : Pion.Bytes) (first : I32),
        read_be16 page (Pion.I32.add layout.header 1#i32) = ok first ∧
        find_freeblock page width (Pion.U8.to_int input.fragments) layout.usable occupied oldTop
          first (Pion.I32.add layout.header 1#i32) = ok (some (plan.target, plan.edit))) := by
    rcases hSpace with h | ⟨hTop, occupied, frags, first, hf, hfirst, hFind⟩
    · exact Or.inl h
    · rw [input.fragmentRead, Result.ok.injEq] at hf
      subst frags
      exact Or.inr ⟨hTop, occupied, first, hfirst, hFind⟩
  obtain ⟨space⟩ := space_outcome _ input.blockWords input.space hwMin (by omega) hu
    holdPositive hTopHi input.fragmentsBound hSpace'
  obtain ⟨writes⟩ := insert_writes hw ha
  obtain ⟨plan', width', oldCount, newCount, newTop, newTarget, hplan', hw', hcOld, hcNew, htNew,
    htarget, htopEq, htargetEq, hcDiff, _, _, _, _⟩ :=
      insert_cell_writes_geometry page out cell layout lengths slot hheader h
  rw [hw, Result.ok.injEq] at hw'
  subst width'
  rw [hp, Result.ok.injEq, Pion.Res.Ok.injEq] at hplan'
  subst plan'
  rw [hold, Result.ok.injEq] at hcOld
  subst oldCount newTop newTarget
  let entries := input.cells.insertIdx slot.val.toNat (⟨plan.target, width⟩ : PageExtent)
  let newLengths := lengths.val.insertIdx slot.val.toNat width
  have hindex : slot.val.toNat ≤ input.cells.length := by omega
  have entriesCount : newCount.val = entries.length := by
    change newCount.val = (input.cells.insertIdx slot.val.toNat ⟨plan.target, width⟩).length
    rw [List.length_insertIdx_of_le_length hindex]
    omega
  have newLen : newLengths = entries.map PageExtent.size := by
    change lengths.val.insertIdx slot.val.toNat width = _
    rw [input.lengthsRead]
    exact (map_insert_extent ⟨plan.target, width⟩ input.cells slot.val.toNat).symm
  have hreads := updated_slots writes g space hbCount hslots htarget
  have hfRead := free_words_after_insert writes g space input.blockWords
  have hfrag := fragments_after_insert writes g space input.fragmentRead
  have htop : plan.top.val ≤ oldTop.val := by
    rcases hSpace' with ⟨_, hTop, hTarget⟩ | ⟨hTop, _⟩
    · rw [hTop, hTarget, i32_sub _ _ (by omega) (by omega)]; omega
    · rw [hTop]
  refine ⟨⟨plan, width, entries, newLengths, space.blocks, newCount, fragmentAfter input.fragments plan.edit,
    hw, hcNew, entriesCount, htNew, by omega, rfl, rfl, newLen, hreads, ?_,
    inserted_bytes_after_insert writes g, space.order, space.allocation, hfRead, ?_, hfrag, ?_, space.bound⟩⟩
  · intro entry hm
    rcases inserted_mem hm with rfl | hm
    · exact ⟨ht, hwMin, hEnd⟩
    · obtain ⟨hlo, hsize, hstop⟩ := input.cellsFit entry hm
      change oldTop.val ≤ entry.start.val at hlo
      exact ⟨htop.trans hlo, hsize, hstop⟩
  · intro entry he' block hb
    rcases inserted_mem he' with rfl | he'
    · exact (space.separate block hb).symm
    · obtain ⟨oldBlock, hOldBlock, hInside⟩ := space.subset block hb
      rcases input.noOverlap entry he' oldBlock hOldBlock with hLeft | hRight
      · exact Or.inl (hLeft.trans hInside.1)
      · exact Or.inr (hInside.2.trans hRight)
  · rw [newLen, total_extent_lengths]
    have hSum := sum_insert_extent ⟨plan.target, width⟩ input.cells slot.val.toNat hindex
    change totalExtentBytes entries = totalExtentBytes input.cells + width.val at hSum
    rw [hSum]
    have hAccount := space.accounting
    change totalExtentBytes space.blocks + width.val + (fragmentAfter input.fragments plan.edit).val +
      plan.top.val = totalExtentBytes input.blocks + input.fragments.val + oldTop.val at hAccount
    have hInput := input.fragmentsCount
    change (input.fragments.val : Int) + totalExtentBytes input.cells + totalExtentBytes input.blocks =
      layout.usable.val - oldTop.val at hInput
    omega

end SqliteProofs
