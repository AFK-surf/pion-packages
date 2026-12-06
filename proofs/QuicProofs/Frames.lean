import QuicProofs.Common

open Aeneas Aeneas.Std Result ControlFlow
open quic

namespace QuicProofs

/-! RFC 9000 §12.4 Table 3 and RFC 9221 §4: which frames each packet level may carry. -/

/-- Frames that Initial and Handshake packets may carry: PADDING, PING, ACK, CRYPTO and
the transport CONNECTION_CLOSE (`0x1c`). -/
def HandshakeFrame : Frame → Prop
  | .Padding _ | .Ping | .Ack _ | .Crypto _ _ => True
  | .ConnectionClose cc => cc.is_app = false
  | _ => False

/-- The Initial and Handshake allowlist is exactly `{0x00, 0x01, 0x02, 0x03, 0x06, 0x1c}`. -/
theorem handshake_level_types (t : U64) (level : PacketLevel) (h : level ≠ .OneRtt) :
    frame_allowed_in_level t level = ok true ↔
      t = 0#u64 ∨ t = 1#u64 ∨ t = 2#u64 ∨ t = 3#u64 ∨ t = 6#u64 ∨ t = 28#u64 := by
  cases level <;> simp_all [frame_allowed_in_level, or_assoc]

/-- 1-RTT packets accept every RFC 9000 frame type (`0x00..0x1e`) and DATAGRAM (`0x30`, `0x31`). -/
theorem one_rtt_types (t : U64) :
    frame_allowed_in_level t .OneRtt = ok true ↔ t.val ≤ 30 ∨ t = 48#u64 ∨ t = 49#u64 := by
  simp [frame_allowed_in_level, or_assoc]

theorem frame_type_code_total (f : Frame) : ∃ c, frame_type_code f = ok c := by
  cases f <;> simp only [frame_type_code] <;> (try split) <;> exact ⟨_, rfl⟩

/-- At the Initial and Handshake levels the encoded type of a frame is admitted exactly when
the frame is PADDING, PING, ACK, CRYPTO or a transport CONNECTION_CLOSE. In particular STREAM,
application CONNECTION_CLOSE (`0x1d`), HANDSHAKE_DONE, NEW_TOKEN, flow-control and
connection-ID frames, and DATAGRAM are rejected. -/
theorem handshake_level_frames (f : Frame) (level : PacketLevel) (h : level ≠ .OneRtt) (c : U64)
    (hc : frame_type_code f = ok c) :
    frame_allowed_in_level c level = ok true ↔ HandshakeFrame f := by
  rw [handshake_level_types c level h]
  cases f
  case Ack a =>
    simp only [frame_type_code] at hc
    split at hc <;> simp only [ok.injEq] at hc <;> subst hc <;> simp only [HandshakeFrame, iff_true] <;> decide
  case Stream sf =>
    simp only [frame_type_code, ok.injEq] at hc; subst hc
    simp only [HandshakeFrame, iff_false]
    split_ifs <;> decide
  case ConnectionClose cc =>
    simp only [frame_type_code, ok.injEq] at hc; subst hc
    simp only [HandshakeFrame]
    cases cc.is_app <;> decide
  case MaxStreams b _ =>
    simp only [frame_type_code, ok.injEq] at hc; subst hc
    simp only [HandshakeFrame, iff_false]; cases b <;> decide
  case StreamsBlocked b _ =>
    simp only [frame_type_code, ok.injEq] at hc; subst hc
    simp only [HandshakeFrame, iff_false]; cases b <;> decide
  case Datagram b _ =>
    simp only [frame_type_code, ok.injEq] at hc; subst hc
    simp only [HandshakeFrame, iff_false]; cases b <;> decide
  all_goals
    simp only [frame_type_code, ok.injEq] at hc; subst hc
    simp only [HandshakeFrame, iff_true, iff_false]
    decide

theorem initial_rejects_app_close :
    frame_allowed_in_level 29#u64 .Initial = ok false ∧
    frame_allowed_in_level 29#u64 .Handshake = ok false := ⟨rfl, rfl⟩

theorem initial_rejects_handshake_done :
    frame_allowed_in_level 30#u64 .Initial = ok false ∧
    frame_allowed_in_level 30#u64 .Handshake = ok false := ⟨rfl, rfl⟩

/-- A frame admitted at its packet's level, as checked by the decoder. -/
def Admitted (level : PacketLevel) (f : Frame) : Prop :=
  ∃ c, frame_type_code f = ok c ∧ frame_allowed_in_level c level = ok true

theorem array_get_spec (a : Pion.Array α) (i : I32) (lo : 0 ≤ i.val) (hi : i.val < a.val.length) :
    Spec (a.get i) (fun x => a.val[i.val.toNat]? = some x) := by
  unfold Pion.Array.get Pion.listGet
  rw [dite_eq_left ⟨lo, by simpa using hi⟩]
  exact spec_ok (by simp [List.get_eq_getElem])

theorem array_length_spec (a : Pion.Array α) (h : a.val.length ≤ 2147483647) :
    Spec a.length (fun n => n.val = a.val.length) := by
  unfold Pion.Array.length Pion.lengthOf
  rw [dite_eq_left h]
  exact spec_ok (by simp)

theorem array_length_ok (a : Pion.Array α) (n : I32) (h : a.length = ok n) :
    n.val = a.val.length := by
  unfold Pion.Array.length Pion.lengthOf at h
  split at h
  · rename_i hl; simp only [ok.injEq] at h; subst h; simp
  · exact (no_success_fail _ h).elim

/-- RFC 9000 §12.4: whenever `decode_frames_for_level` accepts a packet payload, the payload
is non-empty and every decoded frame is admitted at that level. -/
theorem decode_frames_for_level_sound (data : Pion.Bytes) (level : PacketLevel)
    (frames : Pion.Array Frame)
    (h : decode_frames_for_level data level = ok (Pion.Res.Ok frames)) :
    frames.val ≠ [] ∧ ∀ f ∈ frames.val, Admitted level f := by
  unfold decode_frames_for_level at h
  obtain ⟨t, -, ht⟩ := bind_eq_ok h
  cases t with
  | Err e => simp at ht
  | Ok fr =>
    dsimp only at ht
    obtain ⟨n, hn, ht⟩ := bind_eq_ok ht
    have hnv := array_length_ok fr n hn
    split at ht
    · simp at ht
    · rename_i hne
      obtain ⟨n', hn', ht⟩ := bind_eq_ok ht
      rw [hn] at hn'; simp only [ok.injEq] at hn'; subst hn'
      obtain ⟨s, hs, ht⟩ := bind_eq_ok ht
      have hmax := i32_max n
      have z32 : (0#i32 : I32).val = 0 := by rfl
      have post := Spec.unique (spec_loop _
        (fun i : I32 => 0 ≤ i.val ∧ i.val ≤ n.val ∧
          ∀ j : Nat, j < i.val.toNat → ∀ f, fr.val[j]? = some f → Admitted level f)
        (fun i => (n.val - i.val).toNat)
        (fun s => match s with
          | .inl r => r = Pion.Res.Err QuicError.FrameNotAllowedInLevel
          | .inr _ => ∀ f ∈ fr.val, Admitted level f)
        ?_ 0#i32 ⟨by rw [z32], by rw [z32]; omega, by intro j hj; rw [z32] at hj; simp at hj⟩) hs
      · cases s with
        | inl r =>
          simp only at post ht
          rw [post] at ht; simp at ht
        | inr _ =>
          simp only at post ht
          simp only [ok.injEq, Pion.Res.Ok.injEq] at ht
          subst ht
          refine ⟨?_, post⟩
          intro hnil
          apply hne
          have : n.val = 0 := by rw [hnv, hnil]; rfl
          exact (IScalar.eq_equiv n 0#i32).mpr (by rw [this]; rfl)
      · intro i ⟨i0, i1, iall⟩
        unfold decode_frames_for_level_loop0.body
        split
        · rename_i hlt
          change i.val < n.val at hlt
          refine spec_bind (array_get_spec fr i i0 (by omega)) (fun f hf => ?_)
          obtain ⟨c, hc⟩ := frame_type_code_total f
          rw [hc]; simp only [bind_ok]
          obtain ⟨b, hb⟩ : ∃ b, frame_allowed_in_level c level = ok b := by
            cases level <;> exact ⟨_, rfl⟩
          rw [hb]; simp only [bind_ok]
          cases b with
          | false => exact spec_ok rfl
          | true =>
            simp only [Bool.not_true, Bool.false_eq_true, ite_false]
            have hs := succ_i32 i i0 (by omega)
            refine spec_ok ⟨⟨by omega, by omega, ?_⟩, by omega⟩
            intro j hj g hg
            by_cases hji : j < i.val.toNat
            · exact iall j hji g hg
            · have : j = i.val.toNat := by omega
              subst this
              rw [hf] at hg; simp only [Option.some.injEq] at hg; subst hg
              exact ⟨c, hc, hb⟩
        · rename_i hge
          change ¬ i.val < n.val at hge
          refine spec_ok ?_
          intro f hfm
          obtain ⟨j, hj, hjf⟩ := List.mem_iff_getElem.mp hfm
          exact iall j (by omega) f (by rw [List.getElem?_eq_getElem hj, hjf])

end QuicProofs
