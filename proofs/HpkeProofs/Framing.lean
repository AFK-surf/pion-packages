import Models.Hpke
import QuicProofs.Common

open Aeneas Aeneas.Std Result ControlFlow
open hpke QuicProofs

namespace HpkeProofs

/-! RFC 9180 §5.2 sequence numbers and nonces, and the labeled inputs of §4. -/

/-- Every accepted message moves to the next sequence number. -/
theorem sequence_step (n next : U64) (h : next_sequence n = ok (some next)) :
    next.val = n.val + 1 := by
  by_cases bound : n = 18446744073709551615#u64
  · simp [next_sequence, bound] at h
  · have hn : n.val ≠ 18446744073709551615 := fun hv => bound (by
      cases n; congr; exact BitVec.eq_of_toNat_eq hv)
    have fits := u64_lt n
    have he : Pion.U64.add n 1#u64 = next := by
      simpa only [next_sequence, ite_eq_right bound, Result.ok.injEq, Option.some.injEq] using h
    rw [← he, u64_add n 1#u64 (by change n.val + 1 < _; omega)]
    rfl

/-- The last sequence number is refused, so the counter never wraps. -/
theorem sequence_stops : next_sequence 18446744073709551615#u64 = ok none := rfl

/-- The sequence numbers reached by messages that were all accepted. -/
inductive Reaches : U64 → Nat → U64 → Prop
  | start (n : U64) : Reaches n 0 n
  | step {n m next : U64} {k : Nat} :
      Reaches n k m → next_sequence m = ok (some next) → Reaches n (k + 1) next

theorem reaches_val {n m : U64} {k : Nat} (h : Reaches n k m) : m.val = n.val + k := by
  induction h with
  | start => rfl
  | step _ hs ih => rw [sequence_step _ _ hs, ih]; omega

/-- Two different messages of one context never share a sequence number. -/
theorem sequence_unique {n a b : U64} {i j : Nat} (ha : Reaches n i a) (hb : Reaches n j b)
    (hne : i ≠ j) : a ≠ b := by
  intro h
  have va := reaches_val ha
  have vb := reaches_val hb
  rw [h] at va
  omega

private theorem xor_cancel (b x y : BitVec 8) (h : b ^^^ x = b ^^^ y) : x = y := by
  have := congrArg (b ^^^ ·) h
  simpa [← BitVec.xor_assoc] using this

/-- A nonce byte is the base nonce byte XOR one byte of the sequence number. -/
theorem nonce_byte_spec (b : U8) (s : U64) (k : I32) (h0 : 0 ≤ k.val) (h1 : k.val < 64) :
    Spec (nonce_byte b s k) (fun r => r.bv = b.bv ^^^ (s.bv >>> k.val.toNat).setWidth 8) := by
  unfold nonce_byte; rw [Pion.U64.shr_i32_if]
  rw [ite_eq_left ⟨h0, h1⟩]
  simp only [bind_ok]
  refine spec_ok ?_
  generalize k.val.toNat = n
  show ((b.bv.setWidth 32) ^^^ (((s.bv >>> n) &&& (255#64 : BitVec 64)).setWidth 32)).signExtend 8 = _
  rw [BitVec.signExtend_eq_setWidth_of_le _ (by decide)]
  generalize s.bv >>> n = w
  apply BitVec.eq_of_getLsbD_eq
  intro i hi
  change i < 8 at hi
  have cases8 : i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 ∨ i = 4 ∨ i = 5 ∨ i = 6 ∨ i = 7 := by omega
  rcases cases8 with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> simp

private theorem get_spec (b : Pion.Bytes) (i : I32) (n : Nat) (hn : b.val.length = 12) (hi : i.val = n)
    (h : n < 12) : Spec (b.get i) (fun x => b.val[n]? = some x) := by
  refine (bytes_get_spec b i (by omega) (by omega)).weaken (fun x hx => ?_)
  rwa [hi, Int.toNat_natCast] at hx

private theorem set_spec (b : Pion.Bytes) (i : I32) (x : U8) (n : Nat) (hn : b.val.length = 12) (hi : i.val = n)
    (h : n < 12) : Spec (b.set i x) (fun b' => b'.val = b.val.set n x ∧ b'.val.length = 12) := by
  refine (bytes_set_spec b i x (by omega) (by omega)).weaken (fun y hy => ?_)
  rw [hi, Int.toNat_natCast] at hy
  exact ⟨hy, by rw [hy, List.length_set, hn]⟩

/-- `ComputeNonce`: the last eight bytes are the base nonce XOR the big-endian sequence number. -/
theorem message_nonce_spec (base : Pion.Bytes) (s : U64) (hl : base.val.length = 12) :
    Spec (message_nonce base s) (fun r => ∃ out, r = some out ∧ out.val.length = 12 ∧
      ∀ j < 8, ∃ x y, base.val[11 - j]? = some x ∧ out.val[11 - j]? = some y ∧
        y.bv = x.bv ^^^ (s.bv >>> (8 * j)).setWidth 8) := by
  unfold message_nonce
  refine spec_bind (bytes_length_spec base (by omega)) (fun n hn => ?_)
  have hn12 : n = 12#i32 := by
    rw [IScalar.eq_equiv, hn, hl]; rfl
  simp only [hn12, ne_eq, not_true_eq_false, ite_false]
  have l0 : (Pion.Bytes.new 12#i32).val.length = 12 := by simp [Pion.listMake]
  refine spec_bind (get_spec base 0#i32 0 hl rfl (by omega)) (fun a0 _ => ?_)
  refine spec_bind (set_spec _ 0#i32 a0 0 l0 rfl (by omega)) (fun o1 h1 => ?_)
  refine spec_bind (get_spec base 1#i32 1 hl rfl (by omega)) (fun a1 _ => ?_)
  refine spec_bind (set_spec _ 1#i32 a1 1 h1.2 rfl (by omega)) (fun o2 h2 => ?_)
  refine spec_bind (get_spec base 2#i32 2 hl rfl (by omega)) (fun a2 _ => ?_)
  refine spec_bind (set_spec _ 2#i32 a2 2 h2.2 rfl (by omega)) (fun o3 h3 => ?_)
  refine spec_bind (get_spec base 3#i32 3 hl rfl (by omega)) (fun a3 _ => ?_)
  refine spec_bind (set_spec _ 3#i32 a3 3 h3.2 rfl (by omega)) (fun o4 h4 => ?_)
  refine spec_bind (get_spec base 4#i32 4 hl rfl (by omega)) (fun a4 g4 => ?_)
  refine spec_bind (nonce_byte_spec a4 s 56#i32 (by decide) (by decide)) (fun b4 e4 => ?_)
  refine spec_bind (set_spec _ 4#i32 b4 4 h4.2 rfl (by omega)) (fun o5 h5 => ?_)
  refine spec_bind (get_spec base 5#i32 5 hl rfl (by omega)) (fun a5 g5 => ?_)
  refine spec_bind (nonce_byte_spec a5 s 48#i32 (by decide) (by decide)) (fun b5 e5 => ?_)
  refine spec_bind (set_spec _ 5#i32 b5 5 h5.2 rfl (by omega)) (fun o6 h6 => ?_)
  refine spec_bind (get_spec base 6#i32 6 hl rfl (by omega)) (fun a6 g6 => ?_)
  refine spec_bind (nonce_byte_spec a6 s 40#i32 (by decide) (by decide)) (fun b6 e6 => ?_)
  refine spec_bind (set_spec _ 6#i32 b6 6 h6.2 rfl (by omega)) (fun o7 h7 => ?_)
  refine spec_bind (get_spec base 7#i32 7 hl rfl (by omega)) (fun a7 g7 => ?_)
  refine spec_bind (nonce_byte_spec a7 s 32#i32 (by decide) (by decide)) (fun b7 e7 => ?_)
  refine spec_bind (set_spec _ 7#i32 b7 7 h7.2 rfl (by omega)) (fun o8 h8 => ?_)
  refine spec_bind (get_spec base 8#i32 8 hl rfl (by omega)) (fun a8 g8 => ?_)
  refine spec_bind (nonce_byte_spec a8 s 24#i32 (by decide) (by decide)) (fun b8 e8 => ?_)
  refine spec_bind (set_spec _ 8#i32 b8 8 h8.2 rfl (by omega)) (fun o9 h9 => ?_)
  refine spec_bind (get_spec base 9#i32 9 hl rfl (by omega)) (fun a9 g9 => ?_)
  refine spec_bind (nonce_byte_spec a9 s 16#i32 (by decide) (by decide)) (fun b9 e9 => ?_)
  refine spec_bind (set_spec _ 9#i32 b9 9 h9.2 rfl (by omega)) (fun o10 h10 => ?_)
  refine spec_bind (get_spec base 10#i32 10 hl rfl (by omega)) (fun a10 g10 => ?_)
  refine spec_bind (nonce_byte_spec a10 s 8#i32 (by decide) (by decide)) (fun b10 e10 => ?_)
  refine spec_bind (set_spec _ 10#i32 b10 10 h10.2 rfl (by omega)) (fun o11 h11 => ?_)
  refine spec_bind (get_spec base 11#i32 11 hl rfl (by omega)) (fun a11 g11 => ?_)
  refine spec_bind (nonce_byte_spec a11 s 0#i32 (by decide) (by decide)) (fun b11 e11 => ?_)
  refine spec_bind (set_spec _ 11#i32 b11 11 h11.2 rfl (by omega)) (fun o12 h12 => ?_)
  refine spec_ok ⟨o12, rfl, h12.2, fun j hj => ?_⟩
  have len4 := h4.2
  have cases8 : j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 ∨ j = 4 ∨ j = 5 ∨ j = 6 ∨ j = 7 := by omega
  rcases cases8 with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl
  · exact ⟨a11, b11, g11, by simp [h12.1, h11.1, h10.1, h9.1, h8.1, h7.1, h6.1, h5.1, len4], e11⟩
  · exact ⟨a10, b10, g10, by simp [h12.1, h11.1, h10.1, h9.1, h8.1, h7.1, h6.1, h5.1, len4], e10⟩
  · exact ⟨a9, b9, g9, by simp [h12.1, h11.1, h10.1, h9.1, h8.1, h7.1, h6.1, h5.1, len4], e9⟩
  · exact ⟨a8, b8, g8, by simp [h12.1, h11.1, h10.1, h9.1, h8.1, h7.1, h6.1, h5.1, len4], e8⟩
  · exact ⟨a7, b7, g7, by simp [h12.1, h11.1, h10.1, h9.1, h8.1, h7.1, h6.1, h5.1, len4], e7⟩
  · exact ⟨a6, b6, g6, by simp [h12.1, h11.1, h10.1, h9.1, h8.1, h7.1, h6.1, h5.1, len4], e6⟩
  · exact ⟨a5, b5, g5, by simp [h12.1, h11.1, h10.1, h9.1, h8.1, h7.1, h6.1, h5.1, len4], e5⟩
  · exact ⟨a4, b4, g4, by simp [h12.1, h11.1, h10.1, h9.1, h8.1, h7.1, h6.1, h5.1, len4], e4⟩

/-- Different sequence numbers give different nonces. Together with `sequence_unique`, a context
never encrypts two messages under one nonce. -/
theorem nonce_injective (base n : Pion.Bytes) (s t : U64) (hl : base.val.length = 12)
    (hs : message_nonce base s = ok (some n)) (ht : message_nonce base t = ok (some n)) : s = t := by
  obtain ⟨a, ha, -, hsb⟩ := (message_nonce_spec base s hl).unique hs
  obtain ⟨b, hb, -, htb⟩ := (message_nonce_spec base t hl).unique ht
  cases ha
  cases hb
  have bytes : ∀ j < 8, (s.bv >>> (8 * j)).setWidth 8 = (t.bv >>> (8 * j)).setWidth 8 := by
    intro j hj
    obtain ⟨x, y, hx, hy, e⟩ := hsb j hj
    obtain ⟨x', y', hx', hy', e'⟩ := htb j hj
    rw [hx] at hx'
    rw [hy] at hy'
    cases hx'
    cases hy'
    exact xor_cancel _ _ _ (e.symm.trans e')
  have bits : s.bv = t.bv := by
    apply BitVec.eq_of_getLsbD_eq
    intro i hi
    change i < 64 at hi
    have h := congrArg (fun w : BitVec 8 => w.getLsbD (i % 8)) (bytes (i / 8) (by omega))
    have m : i % 8 < 8 := Nat.mod_lt _ (by decide)
    simpa [BitVec.getLsbD_setWidth, BitVec.getLsbD_ushiftRight, m, Nat.div_add_mod] using h
  cases s; cases t; congr

/-! ### Labeled inputs -/

private theorem vmax : max_bytes_len.val = 2147483631 := rfl

private theorem copy_step (d src : List U8) (off i : Nat) (x : U8) (hi : src[i]? = some x)
    (hd : off + src.length ≤ d.length) :
    (d.take off ++ src.take i ++ d.drop (off + i)).set (off + i) x =
      d.take off ++ src.take (i + 1) ++ d.drop (off + (i + 1)) := by
  obtain ⟨hlt, rfl⟩ := List.getElem?_eq_some_iff.mp hi
  have hlen : (d.take off ++ src.take i).length = off + i := by
    rw [List.length_append, List.length_take, List.length_take]; omega
  rw [List.set_append_right (off + i) _ (by omega), hlen, Nat.sub_self,
    List.drop_eq_getElem_cons (by omega), List.set_cons_zero, List.take_succ_eq_append_getElem hlt,
    ← List.append_assoc, List.append_assoc _ [_] _]
  rfl

/-- `put_bytes` overwrites exactly `src.length` bytes at `off` and returns the offset after them. -/
theorem put_bytes_spec (dst src : Pion.Bytes) (off : I32) (h0 : 0 ≤ off.val)
    (hd : off.val + src.val.length ≤ dst.val.length) (hb : dst.val.length ≤ 2147483647) :
    Spec (put_bytes dst off src) (fun r : I32 × Pion.Bytes => r.1.val = off.val + src.val.length ∧
      r.2.val = dst.val.take off.val.toNat ++ src.val ++ dst.val.drop (off.val.toNat + src.val.length)) := by
  have zero : (0#i32 : I32).val = 0 := rfl
  unfold put_bytes
  refine spec_bind (bytes_length_spec src (by omega)) (fun n hn => ?_)
  refine spec_bind (spec_loop _
    (fun s : I32 × Pion.Bytes => 0 ≤ s.1.val ∧ s.1.val ≤ n.val ∧
      s.2.val = dst.val.take off.val.toNat ++ src.val.take s.1.val.toNat ++ dst.val.drop (off.val.toNat + s.1.val.toNat))
    (fun s => (n.val - s.1.val).toNat)
    (fun s : I32 × Pion.Bytes =>
      s.2.val = dst.val.take off.val.toNat ++ src.val ++ dst.val.drop (off.val.toNat + src.val.length))
    ?_ (0#i32, dst) ⟨by dsimp only; rw [zero], by dsimp only; omega, by simp⟩) ?_
  · rintro ⟨i, d⟩ ⟨i0, i1, hcopy⟩
    dsimp only at i0 i1 hcopy ⊢
    unfold put_bytes_loop0.body
    have dlen : d.val.length = dst.val.length := by
      rw [hcopy]; simp only [List.length_append, List.length_take, List.length_drop]; omega
    split
    · rename_i lt
      change i.val < n.val at lt
      have ha := i32_add off i (by omega) (by omega)
      refine spec_bind (bytes_get_spec src i i0 (by omega)) (fun x hx => ?_)
      refine spec_bind (bytes_set_spec d _ x (by omega) (by omega)) (fun d' hd' => ?_)
      have hsucc := succ_i32 i i0 (by omega)
      refine spec_ok ⟨⟨by dsimp only; omega, by dsimp only; omega, ?_⟩, by dsimp only; omega⟩
      dsimp only
      rw [hd', hcopy, ha, show (off.val + i.val).toNat = off.val.toNat + i.val.toNat by omega,
        copy_step _ _ _ _ _ hx (by omega), hsucc, show (i.val + 1).toNat = i.val.toNat + 1 by omega]
    · rename_i ge
      change ¬ i.val < n.val at ge
      refine spec_ok ?_
      dsimp only
      rw [hcopy, show i.val.toNat = src.val.length by omega, List.take_length]
  · rintro ⟨i, d⟩ hr
    have ha := i32_add off n (by omega) (by omega)
    exact spec_ok ⟨by dsimp only; omega, hr⟩

/-- `add_len` is the exact sum when it can be allocated, and `-1` otherwise. -/
theorem add_len_spec (a b : I32) (hb : 0 ≤ b.val) :
    Spec (add_len a b) (fun r => if 0 ≤ a.val ∧ a.val + b.val ≤ 2147483631 then r.val = a.val + b.val else r.val = -1) := by
  have amin := i32_min a
  have bmax := i32_max b
  unfold add_len
  refine spec_ok ?_
  by_cases ok1 : 0 ≤ a.val ∧ a.val + b.val ≤ 2147483631
  · rw [ite_eq_left ok1]
    have hs := i32_sub max_bytes_len a (by rw [vmax]; omega) (by rw [vmax]; omega)
    rw [vmax] at hs
    rw [ite_eq_right]
    · exact i32_add a b (by omega) (by omega)
    · simp only [Bool.or_eq_true, decide_eq_true_eq, not_or]
      refine ⟨⟨⟨?_, ?_⟩, ?_⟩, ?_⟩
      · change ¬ a.val < 0; omega
      · change ¬ b.val < 0; omega
      · change ¬ 2147483631 < a.val; omega
      · change ¬ (Pion.I32.sub max_bytes_len a).val < b.val; omega
  · rw [ite_eq_right ok1, ite_eq_left]
    · rfl
    · simp only [Bool.or_eq_true, decide_eq_true_eq]
      by_cases a0 : a.val < 0
      · exact Or.inl (Or.inl (Or.inl a0))
      · by_cases a1 : 2147483631 < a.val
        · exact Or.inl (Or.inr a1)
        · refine Or.inr ?_
          change (Pion.I32.sub max_bytes_len a).val < b.val
          rw [i32_sub max_bytes_len a (by rw [vmax]; omega) (by rw [vmax]; omega), vmax]
          omega

/-- The input to HKDF is exactly `head || suite_id || label || data`. No byte is dropped, repeated or
left over from another message. -/
theorem labeled_input_exact (head suite label data : Pion.Bytes)
    (fits : head.val.length + suite.val.length + label.val.length + data.val.length ≤ 2147483631) :
    labeled_input head suite label data =
      ok (some ⟨head.val ++ suite.val ++ label.val ++ data.val⟩) := by
  suffices h : Spec (labeled_input head suite label data) (fun r =>
      r = some ⟨head.val ++ suite.val ++ label.val ++ data.val⟩) by
    obtain ⟨x, hx, rfl⟩ := h
    exact hx
  unfold labeled_input
  refine spec_bind (bytes_length_spec head (by omega)) (fun h hh => ?_)
  refine spec_bind (bytes_length_spec suite (by omega)) (fun s hs => ?_)
  refine spec_bind (add_len_spec h s (by omega)) (fun a ha => ?_)
  rw [ite_eq_left (by omega)] at ha
  refine spec_bind (bytes_length_spec label (by omega)) (fun l hl => ?_)
  refine spec_bind (add_len_spec a l (by omega)) (fun b hb => ?_)
  rw [ite_eq_left (by omega)] at hb
  refine spec_bind (bytes_length_spec data (by omega)) (fun d hd => ?_)
  refine spec_bind (add_len_spec b d (by omega)) (fun t ht => ?_)
  rw [ite_eq_left (by omega)] at ht
  rw [ite_eq_right (by change ¬ t.val < 0; omega)]
  have zero : (0#i32 : I32).val = 0 := rfl
  have n0 : (Pion.Bytes.new t).val.length = t.val.toNat := by simp [Pion.listMake]
  refine spec_bind (put_bytes_spec (Pion.Bytes.new t) head 0#i32 (by rw [zero]) (by rw [zero]; omega) (by omega)) ?_
  rintro ⟨p1, o1⟩ ⟨hp1, ho1⟩
  dsimp only at hp1 ho1 ⊢
  rw [zero] at hp1 ho1
  have n1 : o1.val.length = t.val.toNat := by
    rw [ho1]; simp only [List.length_append, List.length_take, List.length_drop]; omega
  have t1 : o1.val.take p1.val.toNat = head.val := by
    rw [ho1, show p1.val.toNat = head.val.length by omega]; simp
  refine spec_bind (put_bytes_spec o1 suite p1 (by omega) (by omega) (by omega)) ?_
  rintro ⟨p2, o2⟩ ⟨hp2, ho2⟩
  dsimp only at hp2 ho2 ⊢
  have n2 : o2.val.length = t.val.toNat := by
    rw [ho2]; simp only [List.length_append, List.length_take, List.length_drop]; omega
  have t2 : o2.val.take p2.val.toNat = head.val ++ suite.val := by
    rw [ho2, t1, show p2.val.toNat = (head.val ++ suite.val).length by rw [List.length_append]; omega, List.take_left]
  refine spec_bind (put_bytes_spec o2 label p2 (by omega) (by omega) (by omega)) ?_
  rintro ⟨p3, o3⟩ ⟨hp3, ho3⟩
  dsimp only at hp3 ho3 ⊢
  have n3 : o3.val.length = t.val.toNat := by
    rw [ho3]; simp only [List.length_append, List.length_take, List.length_drop]; omega
  have t3 : o3.val.take p3.val.toNat = head.val ++ suite.val ++ label.val := by
    rw [ho3, t2, show p3.val.toNat = (head.val ++ suite.val ++ label.val).length by
      rw [List.length_append, List.length_append]; omega, List.take_left]
  refine spec_bind (put_bytes_spec o3 data p3 (by omega) (by omega) (by omega)) ?_
  rintro ⟨p4, o4⟩ ⟨hp4, ho4⟩
  dsimp only at hp4 ho4 ⊢
  rw [t3, List.drop_eq_nil_of_le (by omega), List.append_nil] at ho4
  obtain ⟨bytes⟩ := o4
  exact spec_ok (congrArg (fun l => some (Pion.Bytes.mk l)) ho4)

/-- A labeled input that could not be allocated is refused. Nothing is truncated. -/
theorem labeled_input_bounded (head suite label data : Pion.Bytes)
    (h1 : head.val.length ≤ 2147483647) (h2 : suite.val.length ≤ 2147483647)
    (h3 : label.val.length ≤ 2147483647) (h4 : data.val.length ≤ 2147483647)
    (big : 2147483631 < head.val.length + suite.val.length + label.val.length + data.val.length) :
    labeled_input head suite label data = ok none := by
  suffices h : Spec (labeled_input head suite label data) (fun r => r = none) by
    obtain ⟨x, hx, rfl⟩ := h
    exact hx
  unfold labeled_input
  refine spec_bind (bytes_length_spec head h1) (fun h hh => ?_)
  refine spec_bind (bytes_length_spec suite h2) (fun s hs => ?_)
  refine spec_bind (add_len_spec h s (by omega)) (fun a ha => ?_)
  refine spec_bind (bytes_length_spec label h3) (fun l hl => ?_)
  refine spec_bind (add_len_spec a l (by omega)) (fun b hb => ?_)
  refine spec_bind (bytes_length_spec data h4) (fun d hd => ?_)
  refine spec_bind (add_len_spec b d (by omega)) (fun t ht => ?_)
  have neg : t.val = -1 := by
    split at ha <;> split at hb <;> split at ht <;> omega
  rw [ite_eq_left (by change t.val < 0; omega)]
  exact spec_ok rfl

end HpkeProofs
