import MasqueProofs.Common
import Http3Proofs.Capsule

open Aeneas Aeneas.Std Result ControlFlow «WP» Pion masque Http3Proofs

namespace MasqueProofs

/-!
Thin-wrapper specification for `masque.CapsuleDecoder`, delegating streaming capsule framing
to the shared verified `http3.CapsuleDecoder` (`Http3Proofs.Capsule`).

Semantic body checks (`masque.decode_body raw.kind raw.payload = ok res`) are taken as an
explicit premise over arrived complete `http3.RawCapsule`s only up to and including the first
body error (`DecodeRawSeq`). Unconditional termination of the internal TLV/IP/route loops inside
`decode_body` is outside the scope of this slice.
-/

/-- Active invariant preserved when no failure is latched on `masque.CapsuleDecoder`. -/
def MasqueDecoderInv (d : masque.CapsuleDecoder) : Prop :=
  DecoderInv d.inner ∧
  d.inner.max_known_kind = some 3#u64 ∧
  d.inner.skip_oversized_datagram = true ∧
  d.inner.failure = none ∧
  d.inner.finished = d.finished

/-- Buffered framing-state bounds preserved across both `.Ok` and `.Err` outcomes of `feed`/`finish`. -/
def MasqueDecoderBounded (d : masque.CapsuleDecoder) : Prop :=
  DecoderHeaderBound d.inner ∧
  d.inner.payload.val.length ≤ d.inner.limit.val ∧
  d.inner.max_known_kind = some 3#u64 ∧
  d.inner.skip_oversized_datagram = true

theorem masque_decoder_inv_bounded (d : masque.CapsuleDecoder) (h : MasqueDecoderInv d) :
    MasqueDecoderBounded d :=
  ⟨⟨h.1.1.1, h.1.1.2.1, by have := h.1.1.2.2.1; omega, h.1.1.2.2.2.1⟩,
   h.1.1.2.2.2.2.1, h.2.1, h.2.2.1⟩

/-- Initial invariant for `masque.CapsuleDecoder.new limit` when `0 ≤ limit.val`. -/
theorem masque_capsule_decoder_new_inv (limit : Std.I32) (hlim : 0 ≤ limit.val) :
    Spec (masque.CapsuleDecoder.new limit) (fun r =>
      ∃ d, r = .Ok d ∧ MasqueDecoderInv d ∧ d.inner.limit = limit ∧
        d.inner.used = 0#i32 ∧ d.inner.remaining = 0#u64 ∧
        d.failure = none ∧ d.finished = false) := by
  unfold masque.CapsuleDecoder.new
  refine spec_bind (capsule_decoder_with_policy_inv limit (some 3#u64) true hlim) (fun r hr => ?_)
  rcases hr with ⟨inner, rfl, hinv, hlin, hmk, hso, hu, hr0, hfn, hfin⟩
  exact spec_ok ⟨masque.CapsuleDecoder.mk inner none false, rfl,
    ⟨hinv, hmk, hso, hfn, hfin⟩, hlin, hu, hr0, rfl, rfl⟩

/-- Prefix semantic decoding judgment over complete framed `http3.RawCapsule`s via production
`masque.decode_body`. Covers both `.Ok` and `.Err` outcomes and stops immediately at the first
body error without assuming anything about subsequent raw capsules. -/
inductive DecodeRawSeq : List http3.RawCapsule → Pion.Res (List masque.Capsule) masque.MasqueError → Prop
  | nil : DecodeRawSeq [] (.Ok [])
  | cons_ok {r : http3.RawCapsule} {rs : List http3.RawCapsule} {c : masque.Capsule}
      {res : Pion.Res (List masque.Capsule) masque.MasqueError} :
      masque.decode_body r.kind r.payload = ok (.Ok c) →
      DecodeRawSeq rs res →
      DecodeRawSeq (r :: rs) (match res with | .Ok cs => .Ok (c :: cs) | .Err e => .Err e)
  | cons_err {r : http3.RawCapsule} {rs : List http3.RawCapsule} {err : masque.MasqueError} :
      masque.decode_body r.kind r.payload = ok (.Err err) →
      DecodeRawSeq (r :: rs) (.Err err)

private lemma decode_raw_seq_det {rs : List http3.RawCapsule}
    {r1 r2 : Pion.Res (List masque.Capsule) masque.MasqueError}
    (h1 : DecodeRawSeq rs r1) (h2 : DecodeRawSeq rs r2) : r1 = r2 := by
  induction h1 generalizing r2 with
  | nil => cases h2; rfl
  | @cons_ok r rs c res hb htail ih =>
    cases h2 with
    | @cons_ok _ _ c2 res2 hb2 htail2 =>
      have heq : c = c2 := by
        simpa only [ok.injEq, Pion.Res.Ok.injEq] using hb.symm.trans hb2
      subst heq
      have hsub := ih htail2
      rw [hsub]
    | @cons_err _ _ err2 hb2 =>
      rw [hb] at hb2
      simp at hb2
  | @cons_err r rs err hb =>
    cases h2 with
    | @cons_ok _ _ c2 _ hb2 _ =>
      rw [hb] at hb2
      simp at hb2
    | @cons_err _ _ err2 hb2 =>
      rw [hb] at hb2
      simp only [ok.injEq, Pion.Res.Err.injEq] at hb2
      rw [hb2]

private lemma decode_raw_seq_ok_append_aux {r1 : List http3.RawCapsule}
    {res1 : Pion.Res (List masque.Capsule) masque.MasqueError}
    (h1 : DecodeRawSeq r1 res1) :
    ∀ {cs1 : List masque.Capsule} {r2 : List http3.RawCapsule}
      {res2 : Pion.Res (List masque.Capsule) masque.MasqueError},
      res1 = .Ok cs1 →
      DecodeRawSeq r2 res2 →
      DecodeRawSeq (r1 ++ r2)
        (match res2 with | .Ok cs2 => .Ok (cs1 ++ cs2) | .Err e => .Err e) := by
  induction h1 with
  | nil =>
    intro cs1 r2 res2 heq h2
    cases Pion.Res.Ok.inj heq
    simp only [List.nil_append]
    cases res2 <;> exact h2
  | @cons_ok r tl c res hb htail ih =>
    intro cs1 r2 res2 heq h2
    cases res with
    | Err _ => cases heq
    | Ok tlcs =>
      cases Pion.Res.Ok.inj heq
      simp only [List.cons_append]
      have hrec := ih rfl h2
      cases res2 with
      | Ok cs2 =>
        exact DecodeRawSeq.cons_ok hb hrec
      | Err e =>
        exact DecodeRawSeq.cons_ok hb hrec
  | cons_err _ =>
    intro _ _ _ heq _
    cases heq

lemma decode_raw_seq_ok_append {r1 r2 : List http3.RawCapsule} {cs1 : List masque.Capsule}
    {res2 : Pion.Res (List masque.Capsule) masque.MasqueError}
    (h1 : DecodeRawSeq r1 (.Ok cs1)) (h2 : DecodeRawSeq r2 res2) :
    DecodeRawSeq (r1 ++ r2)
      (match res2 with | .Ok cs2 => .Ok (cs1 ++ cs2) | .Err e => .Err e) := by
  cases res2 with
  | Ok cs2 => exact decode_raw_seq_ok_append_aux h1 rfl h2
  | Err e => exact decode_raw_seq_ok_append_aux h1 rfl h2

private lemma decode_raw_seq_err_append_aux {r1 : List http3.RawCapsule}
    {res1 : Pion.Res (List masque.Capsule) masque.MasqueError}
    (h1 : DecodeRawSeq r1 res1) :
    ∀ {r2 : List http3.RawCapsule} {err : masque.MasqueError},
      res1 = .Err err → DecodeRawSeq (r1 ++ r2) (.Err err) := by
  induction h1 with
  | nil =>
    intro _ _ heq
    cases heq
  | @cons_ok r tl c res hb htail ih =>
    intro r2 err heq
    cases res with
    | Ok _ => cases heq
    | Err e =>
      cases Pion.Res.Err.inj heq
      exact DecodeRawSeq.cons_ok hb (ih rfl)
  | @cons_err r tl e hb =>
    intro r2 err heq
    cases Pion.Res.Err.inj heq
    exact DecodeRawSeq.cons_err hb

lemma decode_raw_seq_err_append {r1 r2 : List http3.RawCapsule} {err : masque.MasqueError}
    (h1 : DecodeRawSeq r1 (.Err err)) :
    DecodeRawSeq (r1 ++ r2) (.Err err) :=
  decode_raw_seq_err_append_aux h1 rfl

private lemma map_h3_error_total (e : http3.H3Error) :
    ∃ me, masque.map_h3_error e = ok me := by
  cases e <;> exact ⟨_, rfl⟩

private lemma run_bytes_strip_one_acc_aux (bs : List U8) :
    ∀ (d d' : http3.CapsuleDecoder) (p q : List http3.RawCapsule) (res : List http3.RawCapsule),
      run_bytes d bs (p ++ q) = ok (.Ok res, d') →
      ∃ rs, res = p ++ rs ∧ run_bytes d bs q = ok (.Ok rs, d') := by
  induction bs with
  | nil =>
    intro d d' p q res hpq
    simp only [run_bytes, ok.injEq, Prod.mk.injEq, Pion.Res.Ok.injEq] at hpq
    rcases hpq with ⟨rfl, rfl⟩
    exact ⟨q, rfl, rfl⟩
  | cons b tl ih =>
    intro d d' p q res hpq
    rw [run_bytes_cons] at hpq ⊢
    obtain ⟨⟨r, d1⟩, hr, htail⟩ := bind_eq_ok hpq
    rw [hr, bind_ok]
    dsimp only at htail ⊢
    cases r with
    | Err _ => simp at htail
    | Ok oc =>
      cases oc with
      | none => exact ih d1 d' p q res htail
      | some c =>
        have htail' : run_bytes d1 tl (p ++ (q ++ [c])) = ok (.Ok res, d') := by
          simpa [List.append_assoc] using htail
        obtain ⟨rs, hrs, hrun'⟩ := ih d1 d' p (q ++ [c]) res htail'
        exact ⟨rs, hrs, hrun'⟩

private lemma run_bytes_strip_one_acc (d d' : http3.CapsuleDecoder) (bs : List U8)
    (cap : http3.RawCapsule) (res : List http3.RawCapsule)
    (h : run_bytes d bs [cap] = ok (.Ok res, d')) :
    ∃ tail, res = cap :: tail ∧ run_bytes d bs [] = ok (.Ok tail, d') := by
  simpa using run_bytes_strip_one_acc_aux bs d d' [cap] [] res h

/-- Sticky error latching on `masque.CapsuleDecoder.feed` and `finish`: once `failure = some err`,
any subsequent `feed` or `finish` returns `err` unchanged without mutating the decoder. -/
theorem masque_capsule_feed_error_latching (self : masque.CapsuleDecoder) (chunk : Pion.Bytes)
    (err : masque.MasqueError) (hfail : self.failure = some err) :
    masque.CapsuleDecoder.feed self chunk = ok (.Err err, self) ∧
      masque.CapsuleDecoder.finish self = ok (.Err err, self) := by
  constructor
  · unfold masque.CapsuleDecoder.feed
    rw [hfail]
  · unfold masque.CapsuleDecoder.finish
    rw [hfail]

/-- Behavior of `masque.CapsuleDecoder.feed` after `finish` (with no latched `failure`):
empty chunks succeed cleanly with an empty array while non-empty chunks fail with `MasqueError.Closed`
without overwriting `failure`. -/
theorem masque_capsule_feed_finished_spec (self : masque.CapsuleDecoder) (chunk : Pion.Bytes)
    (hnf : self.failure = none) (hfin : self.finished = true)
    (hmax : chunk.val.length ≤ 2147483647) :
    masque.CapsuleDecoder.feed self chunk =
      if chunk.val.length = 0 then ok (.Ok (Pion.Array.ofList []), self)
      else ok (.Err masque.MasqueError.Closed, self) := by
  unfold masque.CapsuleDecoder.feed
  rw [hnf]
  dsimp only
  rw [ite_eq_left hfin]
  obtain ⟨len, hlen, hlenv⟩ := bytes_length_spec chunk hmax
  rw [hlen, bind_ok]
  by_cases hem : chunk.val.length = 0
  · rw [ite_eq_left hem]
    have hnot : ¬ (len != 0#i32) = true := by
      have hz : (0#i32 : I32).val = 0 := rfl
      have hlz : len = 0#i32 := i32_ext_of_val (by omega)
      simp [hlz]
    rw [bind_ok, ite_eq_right hnot]
    have hloop : masque.CapsuleDecoder.take_capsules_loop0 chunk 0#i32 none self (Pion.Array.ofList []) =
        ok (0#i32, none, self, Pion.Array.ofList []) := by
      rw [masque.CapsuleDecoder.take_capsules_loop0, loop.eq_1]
      unfold masque.CapsuleDecoder.take_capsules_loop0.body
      dsimp only
      rw [hlen, bind_ok]
      have h0 : ¬ (0#i32 < len) := by change ¬ (0#i32 : I32).val < len.val; have hz : (0#i32 : I32).val = 0 := rfl; omega
      rw [ite_eq_right h0, bind_ok]
    have htc : masque.CapsuleDecoder.take_capsules self chunk = ok (.Ok (Pion.Array.ofList []), self) := by
      unfold masque.CapsuleDecoder.take_capsules
      dsimp only
      rw [hloop, bind_ok]
      rfl
    rw [htc, bind_ok]
    rfl
  · rw [ite_eq_right hem]
    have hnz : (len != 0#i32) = true := by
      rw [bne_iff_ne]
      intro heq
      have hz : (0#i32 : I32).val = 0 := rfl
      have := congrArg (fun x : I32 => x.val) heq
      omega
    rw [bind_ok, ite_eq_left hnz]

/-- End-of-stream `masque.CapsuleDecoder.finish` specification delegating directly to
`http3.CapsuleDecoder.finish` and mapping any `Truncated`/error through `masque.map_h3_error`. -/
theorem masque_capsule_finish_spec (self : masque.CapsuleDecoder) :
    match self.failure with
    | some err => masque.CapsuleDecoder.finish self = ok (.Err err, self)
    | none =>
      match self.inner.failure with
      | some h3e =>
        ∃ err, masque.map_h3_error h3e = ok err ∧
          masque.CapsuleDecoder.finish self = ok (.Err err, { self with failure := some err })
      | none =>
        if self.inner.used ≠ 0#i32 ∨ self.inner.remaining ≠ 0#u64 then
          masque.CapsuleDecoder.finish self =
            ok (.Err masque.MasqueError.Truncated,
              masque.CapsuleDecoder.mk
                { self.inner with failure := some http3.H3Error.Truncated }
                (some masque.MasqueError.Truncated)
                self.finished)
        else
          masque.CapsuleDecoder.finish self =
            ok (.Ok (),
              masque.CapsuleDecoder.mk
                { self.inner with finished := true }
                self.failure
                true) := by
  cases hf : self.failure with
  | some err =>
    exact (masque_capsule_feed_error_latching self (Pion.Bytes.new 0#i32) err hf).2
  | none =>
    dsimp only
    have hinner := capsule_finish_spec self.inner
    cases hif : self.inner.failure with
    | some h3e =>
      rw [hif] at hinner
      obtain ⟨err, hm⟩ := map_h3_error_total h3e
      refine ⟨err, hm, ?_⟩
      unfold masque.CapsuleDecoder.finish
      rw [hf]
      dsimp only
      rw [hinner, bind_ok]
      change (Std.bind (masque.map_h3_error h3e) fun err_1 =>
        ok (Pion.Res.Err err_1, { self with failure := some err_1 })) = _
      rw [hm, bind_ok]
    | none =>
      rw [hif] at hinner
      by_cases htr : self.inner.used ≠ 0#i32 ∨ self.inner.remaining ≠ 0#u64
      · rw [ite_eq_left htr] at hinner ⊢
        unfold masque.CapsuleDecoder.finish
        rw [hf]
        dsimp only
        rw [hinner, bind_ok]
        change (Std.bind (masque.map_h3_error http3.H3Error.Truncated) fun err_1 =>
          ok (Pion.Res.Err err_1,
            masque.CapsuleDecoder.mk
              { self.inner with failure := some http3.H3Error.Truncated }
              (some err_1)
              self.finished)) = _
        have hmt : masque.map_h3_error http3.H3Error.Truncated = ok masque.MasqueError.Truncated := by
          unfold masque.map_h3_error
          rfl
        rw [hmt, bind_ok]
      · rw [ite_eq_right htr] at hinner ⊢
        unfold masque.CapsuleDecoder.finish
        rw [hf]
        dsimp only
        rw [hinner, bind_ok]
        rfl

private lemma take_capsules_loop0_unfold (ch : Pion.Bytes) (pos : I32)
    (fa : Option masque.MasqueError) (self : masque.CapsuleDecoder) (out : Pion.Array masque.Capsule) :
    masque.CapsuleDecoder.take_capsules_loop0 ch pos fa self out =
      (do
        let r ← masque.CapsuleDecoder.take_capsules_loop0.body ch pos fa self out
        match r with
        | .cont y => masque.CapsuleDecoder.take_capsules_loop0 ch y.1 y.2.1 y.2.2.1 y.2.2.2
        | .done x => ok x) := by
  rw [masque.CapsuleDecoder.take_capsules_loop0, loop.eq_1]
  congr 1
  funext r
  cases r with
  | done x => rfl
  | cont y => rcases y with ⟨a, b, c, d⟩; rfl

private lemma take_capsules_loop0_done_failed (chunk : Pion.Bytes) (pos : I32)
    (err : masque.MasqueError) (self : masque.CapsuleDecoder) (out : Pion.Array masque.Capsule)
    (hmax : chunk.val.length ≤ 2147483647) :
    masque.CapsuleDecoder.take_capsules_loop0 chunk pos (some err) self out =
      ok (pos, some err, self, out) := by
  rw [masque.CapsuleDecoder.take_capsules_loop0, loop.eq_1]
  unfold masque.CapsuleDecoder.take_capsules_loop0.body
  dsimp only
  obtain ⟨_, hlen, _⟩ := bytes_length_spec chunk hmax
  simp only [hlen, bind_ok]
  split <;> simp only [bind_ok]

private lemma take_capsules_loop0_from_raw (k : Nat) (self : masque.CapsuleDecoder)
    (chunk : Pion.Bytes) (pos : I32) (out : Pion.Array masque.Capsule)
    (raw_tail : List http3.RawCapsule) (inner_end : http3.CapsuleDecoder)
    (mres : Pion.Res (List masque.Capsule) masque.MasqueError)
    (hinv : MasqueDecoderInv self) (hnf : self.failure = none) (hopen : self.finished = false)
    (hp0 : 0 ≤ pos.val) (hp1 : pos.val ≤ chunk.val.length)
    (hk : (chunk.val.length - pos.val).toNat ≤ k)
    (hmax : chunk.val.length ≤ 2147483647)
    (hrun : run_bytes self.inner (chunk.val.drop pos.val.toNat) [] = ok (.Ok raw_tail, inner_end))
    (hdec : DecodeRawSeq raw_tail mres) :
    ∃ (pos1 : I32) (failed1 : Option masque.MasqueError)
      (self1 : masque.CapsuleDecoder) (out1 : Pion.Array masque.Capsule),
      masque.CapsuleDecoder.take_capsules_loop0 chunk pos none self out =
        ok (pos1, failed1, self1, out1) ∧
      MasqueDecoderInv self1 ∧
      self1.inner.limit = self.inner.limit ∧
      self1.failure = none ∧ self1.finished = false ∧
      match mres with
      | .Ok caps =>
        failed1 = none ∧ out1.val = out.val ++ caps ∧ self1.inner = inner_end
      | .Err err =>
        failed1 = some err := by
  induction k generalizing self pos out raw_tail mres with
  | zero =>
    have hpeq : pos.val = chunk.val.length := by omega
    have hdrop : chunk.val.drop pos.val.toNat = [] := List.drop_eq_nil_of_le (by omega)
    rw [hdrop] at hrun
    simp only [run_bytes, ok.injEq, Prod.mk.injEq, Pion.Res.Ok.injEq] at hrun
    rcases hrun with ⟨rfl, rfl⟩
    have hm : mres = .Ok [] := decode_raw_seq_det hdec DecodeRawSeq.nil
    subst hm
    have hloop : masque.CapsuleDecoder.take_capsules_loop0 chunk pos none self out =
        ok (pos, none, self, out) := by
      rw [take_capsules_loop0_unfold]
      unfold masque.CapsuleDecoder.take_capsules_loop0.body
      dsimp only
      obtain ⟨len, hlen, hlenv⟩ := bytes_length_spec chunk hmax
      rw [hlen, bind_ok]
      have hnot : ¬ (pos < len) := by change ¬ pos.val < len.val; omega
      rw [ite_eq_right hnot, bind_ok]
    exact ⟨pos, none, self, out, hloop, hinv, rfl, hnf, hopen, rfl, by simp, rfl⟩
  | succ m ih =>
    obtain ⟨len, hlen, hlenv⟩ := bytes_length_spec chunk hmax
    by_cases hpeq : pos.val = chunk.val.length
    · have hdrop : chunk.val.drop pos.val.toNat = [] := List.drop_eq_nil_of_le (by omega)
      rw [hdrop] at hrun
      simp only [run_bytes, ok.injEq, Prod.mk.injEq, Pion.Res.Ok.injEq] at hrun
      rcases hrun with ⟨rfl, rfl⟩
      have hm : mres = .Ok [] := decode_raw_seq_det hdec DecodeRawSeq.nil
      subst hm
      have hloop : masque.CapsuleDecoder.take_capsules_loop0 chunk pos none self out =
          ok (pos, none, self, out) := by
        rw [take_capsules_loop0_unfold]
        unfold masque.CapsuleDecoder.take_capsules_loop0.body
        dsimp only
        rw [hlen, bind_ok]
        have hnot : ¬ (pos < len) := by change ¬ pos.val < len.val; omega
        rw [ite_eq_right hnot, bind_ok]
      exact ⟨pos, none, self, out, hloop, hinv, rfl, hnf, hopen, rfl, by simp, rfl⟩
    · have hplt : pos.val < chunk.val.length := by omega
      have hplt_i : pos < len := by change pos.val < len.val; omega
      have hfo := capsule_feed_one_contract self.inner chunk pos (fun _ => hinv.1) hmax
      rw [hinv.2.2.2.1] at hfo
      dsimp only at hfo
      have hnb : ¬ (pos.val < 0 ∨ chunk.val.length < pos.val) := by omega
      have hfin_f : self.inner.finished = false := hinv.2.2.2.2.trans hopen
      rw [ite_eq_right hnb, ite_eq_right (by simp [hfin_f])] at hfo
      obtain ⟨⟨fres, inner1⟩, hfo_eq, hl1, hmk1, hso1, hfn1, hsp⟩ := hfo
      cases fres with
      | Err h3e =>
        rcases hsp with ⟨_, _, _, _, inner1_raw, _, _, _, hrun_err⟩
        simp only [hrun] at hrun_err
        simp at hrun_err
      | Ok pair =>
        rcases pair with ⟨next_pos, oc⟩
        rcases hsp with ⟨hinv1, hnf1, _, hnp1, hgt_f, _, hnone_e, hrun_step⟩
        have hinv_s1 : MasqueDecoderInv { self with inner := inner1 } :=
          ⟨hinv1, hmk1.trans hinv.2.1, hso1.trans hinv.2.2.1, hnf1, hfn1.trans hopen.symm⟩
        have hdrop_eq := hrun_step [] []
        simp only [List.append_nil, List.nil_append] at hdrop_eq
        cases oc with
        | none =>
          have hnp_end : next_pos.val = chunk.val.length := hnone_e rfl
          have hdrop_n : chunk.val.drop next_pos.val.toNat = [] := List.drop_eq_nil_of_le (by omega)
          rw [emitList, hdrop_n, hrun] at hdrop_eq
          unfold run_bytes at hdrop_eq
          simp only [ok.injEq, Prod.mk.injEq, Pion.Res.Ok.injEq] at hdrop_eq
          rcases hdrop_eq with ⟨rfl, rfl⟩
          have hm : mres = .Ok [] := decode_raw_seq_det hdec DecodeRawSeq.nil
          subst hm
          have hstep : masque.CapsuleDecoder.feed_step self chunk pos out =
              ok (.Ok next_pos, { self with inner := inner_end }, out) := by
            unfold masque.CapsuleDecoder.feed_step
            rw [hfo_eq, bind_ok]
            rfl
          have hnext_loop : masque.CapsuleDecoder.take_capsules_loop0 chunk next_pos none
              { self with inner := inner_end } out = ok (next_pos, none, { self with inner := inner_end }, out) := by
            rw [take_capsules_loop0_unfold]
            unfold masque.CapsuleDecoder.take_capsules_loop0.body
            dsimp only
            rw [hlen, bind_ok]
            have hnot : ¬ (next_pos < len) := by change ¬ next_pos.val < len.val; omega
            rw [ite_eq_right hnot, bind_ok]
          have hbody : masque.CapsuleDecoder.take_capsules_loop0.body chunk pos none self out =
              ok (ControlFlow.cont (next_pos, none, { self with inner := inner_end }, out)) := by
            unfold masque.CapsuleDecoder.take_capsules_loop0.body
            dsimp only
            rw [hlen, bind_ok]
            rw [ite_eq_left hplt_i, hstep, bind_ok]
            rfl
          have hloop : masque.CapsuleDecoder.take_capsules_loop0 chunk pos none self out =
              ok (next_pos, none, { self with inner := inner_end }, out) := by
            rw [take_capsules_loop0_unfold, hbody, bind_ok]
            exact hnext_loop
          exact ⟨next_pos, none, { self with inner := inner_end }, out, hloop, hinv_s1, hl1, hnf, hopen,
            rfl, by simp, rfl⟩
        | some raw =>
          simp only [emitList] at hdrop_eq
          rw [hrun] at hdrop_eq
          obtain ⟨raw_tail', hraw_eq, hrun_tail⟩ :=
            run_bytes_strip_one_acc inner1 inner_end (chunk.val.drop next_pos.val.toNat) raw raw_tail hdrop_eq.symm
          subst hraw_eq
          have hstep_gt : pos.val < next_pos.val := hgt_f hplt
          cases hdec with
          | @cons_ok _ _ c res' hdb htail_dec =>
            have hstep : masque.CapsuleDecoder.feed_step self chunk pos out =
                ok (.Ok next_pos, { self with inner := inner1 }, Pion.Array.push out c) := by
              unfold masque.CapsuleDecoder.feed_step
              rw [hfo_eq, bind_ok]
              change (Std.bind (masque.decode_body raw.kind raw.payload) fun __t_4 =>
                match __t_4 with
                | Pion.Res.Ok cap => ok (Pion.Res.Ok next_pos, { self with inner := inner1 }, Pion.Array.push out cap)
                | Pion.Res.Err err => ok (Pion.Res.Err err, { self with inner := inner1 }, out)) = _
              rw [hdb, bind_ok]
            obtain ⟨pos1, failed1, self1, out1, hnext_loop, hinv_rec, hl_rec, hnf_rec, hopen_rec, hres_rec⟩ :=
              ih { self with inner := inner1 } next_pos (Pion.Array.push out c) raw_tail' res'
                hinv_s1 hnf hopen (by omega) hnp1 (by omega) hrun_tail htail_dec
            have hbody : masque.CapsuleDecoder.take_capsules_loop0.body chunk pos none self out =
                ok (ControlFlow.cont (next_pos, none, { self with inner := inner1 }, Pion.Array.push out c)) := by
              unfold masque.CapsuleDecoder.take_capsules_loop0.body
              dsimp only
              rw [hlen, bind_ok]
              rw [ite_eq_left hplt_i, hstep, bind_ok]
              rfl
            have hloop : masque.CapsuleDecoder.take_capsules_loop0 chunk pos none self out =
                ok (pos1, failed1, self1, out1) := by
              rw [take_capsules_loop0_unfold, hbody, bind_ok]
              exact hnext_loop
            refine ⟨pos1, failed1, self1, out1, hloop, hinv_rec, hl_rec.trans hl1, hnf_rec, hopen_rec, ?_⟩
            cases res' with
            | Err e => exact hres_rec
            | Ok cs =>
              rcases hres_rec with ⟨rfl, hout1, rfl⟩
              refine ⟨rfl, ?_, rfl⟩
              simpa [Pion.Array.push, List.append_assoc] using hout1
          | @cons_err _ _ err hdb =>
            have hstep : masque.CapsuleDecoder.feed_step self chunk pos out =
                ok (.Err err, { self with inner := inner1 }, out) := by
              unfold masque.CapsuleDecoder.feed_step
              rw [hfo_eq, bind_ok]
              change (Std.bind (masque.decode_body raw.kind raw.payload) fun __t_4 =>
                match __t_4 with
                | Pion.Res.Ok cap => ok (Pion.Res.Ok next_pos, { self with inner := inner1 }, Pion.Array.push out cap)
                | Pion.Res.Err err => ok (Pion.Res.Err err, { self with inner := inner1 }, out)) = _
              rw [hdb, bind_ok]
            have hbody : masque.CapsuleDecoder.take_capsules_loop0.body chunk pos none self out =
                ok (ControlFlow.cont (pos, some err, { self with inner := inner1 }, out)) := by
              unfold masque.CapsuleDecoder.take_capsules_loop0.body
              dsimp only
              rw [hlen, bind_ok]
              rw [ite_eq_left hplt_i, hstep, bind_ok]
              rfl
            have hloop : masque.CapsuleDecoder.take_capsules_loop0 chunk pos none self out =
                ok (pos, some err, { self with inner := inner1 }, out) := by
              rw [take_capsules_loop0_unfold, hbody, bind_ok]
              exact take_capsules_loop0_done_failed chunk pos err { self with inner := inner1 } out hmax
            exact ⟨pos, some err, { self with inner := inner1 }, out, hloop, hinv_s1, hl1, hnf, hopen, rfl⟩

/-- `masque.CapsuleDecoder.feed` contract for active decoders (`failure = none`, `finished = false`)
when underlying `http3` framing emits `raw_all` with semantic check `DecodeRawSeq raw_all mres`:
inherits framing bounds, produces the decoded capsules or stops & latches at the first body error. -/
theorem masque_capsule_feed_bounds (self : masque.CapsuleDecoder) (chunk : Pion.Bytes)
    (raw_all : List http3.RawCapsule) (inner_end : http3.CapsuleDecoder)
    (mres : Pion.Res (List masque.Capsule) masque.MasqueError)
    (hinv : MasqueDecoderInv self) (hnf : self.failure = none) (hopen : self.finished = false)
    (hmax : chunk.val.length ≤ 2147483647)
    (hrun : run_bytes self.inner chunk.val [] = ok (.Ok raw_all, inner_end))
    (hdec : DecodeRawSeq raw_all mres) :
    ∃ self', masque.CapsuleDecoder.feed self chunk =
      ok (match mres with | .Ok cs => .Ok ⟨cs⟩ | .Err e => .Err e, self') ∧
      MasqueDecoderBounded self' ∧
      self'.inner.limit = self.inner.limit ∧
      self'.finished = false ∧
      match mres with
      | .Ok _ => MasqueDecoderInv self' ∧ self'.failure = none ∧ self'.inner = inner_end
      | .Err e => self'.failure = some e := by
  have hz : (0#i32 : I32).val = 0 := rfl
  have hrun0 : run_bytes self.inner (chunk.val.drop (0#i32 : I32).val.toNat) [] = ok (.Ok raw_all, inner_end) := by
    simpa [hz] using hrun
  obtain ⟨pos1, failed1, self1, out1, hloop, hinv1, hl1, hnf1, hopen1, hsp⟩ :=
    take_capsules_loop0_from_raw chunk.val.length self chunk 0#i32 (Pion.Array.ofList [])
      raw_all inner_end mres hinv hnf hopen (by rw [hz]) (by rw [hz]; omega)
      (by rw [hz]; omega) hmax hrun0 hdec
  have hof : (do if self.finished then do let __t_1 ← Pion.Bytes.length chunk; ok (__t_1 != 0#i32) else ok false) = ok false :=
    ite_eq_right (by simp [hopen])
  cases mres with
  | Ok cs =>
    rcases hsp with ⟨rfl, hout1, rfl⟩
    have hout_eq : out1 = ⟨cs⟩ := by cases out1; simp at hout1; exact congrArg Pion.Array.mk hout1
    refine ⟨self1, ?_, masque_decoder_inv_bounded self1 hinv1, hl1, hopen1, hinv1, hnf1, rfl⟩
    have htc : masque.CapsuleDecoder.take_capsules self chunk = ok (Pion.Res.Ok out1, self1) := by
      unfold masque.CapsuleDecoder.take_capsules
      dsimp only
      rw [hloop, bind_ok]
      rfl
    unfold masque.CapsuleDecoder.feed
    rw [hnf]
    dsimp only
    rw [hof, bind_ok, ite_eq_right (by simp), htc, bind_ok, hout_eq]
    rfl
  | Err err =>
    subst hsp
    refine ⟨{ self1 with failure := some err }, ?_, masque_decoder_inv_bounded self1 hinv1, hl1, hopen1, rfl⟩
    have htc : masque.CapsuleDecoder.take_capsules self chunk = ok (Pion.Res.Err err, self1) := by
      unfold masque.CapsuleDecoder.take_capsules
      dsimp only
      rw [hloop, bind_ok]
      rfl
    unfold masque.CapsuleDecoder.feed
    rw [hnf]
    dsimp only
    rw [hof, bind_ok, ite_eq_right (by simp), htc, bind_ok]
    rfl

/-- Intra-chunk first semantic error truncation and sticky latching on `masque.CapsuleDecoder`:
if decoding the `raw1` prefix hits semantic error `err` (`DecodeRawSeq raw1 (.Err err)`),
any arbitrary suffix of arrived raw capsules `raw2` in the same `feed` is truncated/ignored,
`feed` latches `failure = some err`, and all subsequent `feed`/`finish` calls return `err`. -/
theorem masque_capsule_causal_first_error_sticky (d0 : masque.CapsuleDecoder)
    (chunk next_chunk : Pion.Bytes) (raw1 raw2 : List http3.RawCapsule)
    (inner_end : http3.CapsuleDecoder) (err : masque.MasqueError)
    (hinv : MasqueDecoderInv d0) (hnf : d0.failure = none) (hopen : d0.finished = false)
    (hmax : chunk.val.length ≤ 2147483647)
    (hrun : run_bytes d0.inner chunk.val [] = ok (.Ok (raw1 ++ raw2), inner_end))
    (hdec1 : DecodeRawSeq raw1 (.Err err)) :
    ∃ d1, masque.CapsuleDecoder.feed d0 chunk = ok (.Err err, d1) ∧
      MasqueDecoderBounded d1 ∧
      d1.failure = some err ∧
      masque.CapsuleDecoder.feed d1 next_chunk = ok (.Err err, d1) ∧
      masque.CapsuleDecoder.finish d1 = ok (.Err err, d1) := by
  have hdec_all : DecodeRawSeq (raw1 ++ raw2) (.Err err) := decode_raw_seq_err_append hdec1
  obtain ⟨d1, hf, hbd, _, _, hf1⟩ :=
    masque_capsule_feed_bounds d0 chunk (raw1 ++ raw2) inner_end (.Err err)
      hinv hnf hopen hmax hrun hdec_all
  have hlat := masque_capsule_feed_error_latching d1 next_chunk err hf1
  exact ⟨d1, hf, hbd, hf1, hlat.1, hlat.2⟩

/-- Chunk-splitting equivalence for `masque.CapsuleDecoder.feed` under the shared HTTP/3
capsule stream semantics and explicit per-capsule `DecodeRawSeq` body checks:
when `pref` succeeds with `cs1` and `suff` yields `res2` (either `.Ok cs2` or `.Err e`),
feeding `comb` (`comb.val = pref.val ++ suff.val`) yields `.Ok (cs1 ++ cs2)` or `.Err e`. -/
theorem masque_capsule_feed_split_equiv (d0 : masque.CapsuleDecoder) (pref suff comb : Pion.Bytes)
    (raw1 raw2 : List http3.RawCapsule) (i1 i2 : http3.CapsuleDecoder)
    (cs1 : List masque.Capsule) (res2 : Pion.Res (List masque.Capsule) masque.MasqueError)
    (hinv : MasqueDecoderInv d0) (hnf : d0.failure = none) (hopen : d0.finished = false)
    (hsplit : comb.val = pref.val ++ suff.val) (hmax : comb.val.length ≤ 2147483647)
    (hrun1 : run_bytes d0.inner pref.val [] = ok (.Ok raw1, i1))
    (hdec1 : DecodeRawSeq raw1 (.Ok cs1))
    (hrun2 : run_bytes i1 suff.val [] = ok (.Ok raw2, i2))
    (hdec2 : DecodeRawSeq raw2 res2) :
    ∃ d1, masque.CapsuleDecoder.feed d0 pref = ok (.Ok ⟨cs1⟩, d1) ∧
      MasqueDecoderInv d1 ∧ d1.failure = none ∧ d1.finished = false ∧
      ∃ d2, masque.CapsuleDecoder.feed d1 suff =
          ok (match res2 with | .Ok cs2 => .Ok ⟨cs2⟩ | .Err e => .Err e, d2) ∧
        ∃ dc, masque.CapsuleDecoder.feed d0 comb =
          ok (match res2 with | .Ok cs2 => .Ok ⟨cs1 ++ cs2⟩ | .Err e => .Err e, dc) := by
  have hpmax : pref.val.length ≤ 2147483647 := by
    have : pref.val.length ≤ comb.val.length := by simp [hsplit]
    omega
  have hsmax : suff.val.length ≤ 2147483647 := by
    have : suff.val.length ≤ comb.val.length := by simp [hsplit]
    omega
  obtain ⟨d1, hf1, _, _, hfin1, hinv1, hnf1, hi1⟩ :=
    masque_capsule_feed_bounds d0 pref raw1 i1 (.Ok cs1) hinv hnf hopen hpmax hrun1 hdec1
  have hrun2' : run_bytes d1.inner suff.val [] = ok (.Ok raw2, i2) := by
    rw [hi1]; exact hrun2
  have hrun_c : run_bytes d0.inner comb.val [] = ok (.Ok (raw1 ++ raw2), i2) := by
    rw [hsplit, run_bytes_append_ok d0.inner pref.val suff.val [] raw1 i1 hrun1]
    exact run_bytes_acc_ok i1 suff.val raw1 raw2 i2 hrun2
  cases res2 with
  | Ok cs2 =>
    obtain ⟨d2, hf2, _, _, _⟩ :=
      masque_capsule_feed_bounds d1 suff raw2 i2 (.Ok cs2) hinv1 hnf1 hfin1 hsmax hrun2' hdec2
    have hdec_c := decode_raw_seq_ok_append hdec1 hdec2
    obtain ⟨dc, hfc, _, _, _⟩ :=
      masque_capsule_feed_bounds d0 comb (raw1 ++ raw2) i2 (.Ok (cs1 ++ cs2))
        hinv hnf hopen hmax hrun_c hdec_c
    exact ⟨d1, hf1, hinv1, hnf1, hfin1, d2, hf2, dc, hfc⟩
  | Err e =>
    obtain ⟨d2, hf2, _, _, _⟩ :=
      masque_capsule_feed_bounds d1 suff raw2 i2 (.Err e) hinv1 hnf1 hfin1 hsmax hrun2' hdec2
    have hdec_c := decode_raw_seq_ok_append hdec1 hdec2
    obtain ⟨dc, hfc, _, _, _⟩ :=
      masque_capsule_feed_bounds d0 comb (raw1 ++ raw2) i2 (.Err e)
        hinv hnf hopen hmax hrun_c hdec_c
    exact ⟨d1, hf1, hinv1, hnf1, hfin1, d2, hf2, dc, hfc⟩

end MasqueProofs
