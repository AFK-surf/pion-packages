import PionLean.Refine
import Models.Disco
import Px.Disco
import Reps.Netaddr
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.disco.Timings.instPlain : Plain Pt.disco.Timings := {}
instance Pt.disco.EpState.instPlain : Plain Pt.disco.EpState := {}
instance Pt.disco.TxId.instPlain : Plain Pt.disco.TxId := {}
instance Pt.disco.SentPing.instPlain : Plain Pt.disco.SentPing := {}
instance Pt.disco.PathKind.instPlain : Plain Pt.disco.PathKind := {}
namespace Pt.disco.PathKind
deriving instance ReflBEq, LawfulBEq for Pt.disco.PathKind
end Pt.disco.PathKind
instance Pt.disco.PeerPathStatus.instPlain : Plain Pt.disco.PeerPathStatus := {}
instance Pt.disco.AddrQuality.instPlain : Plain Pt.disco.AddrQuality := {}
instance Pt.disco.RxVia.instPlain : Plain Pt.disco.RxVia := {}
instance Pt.disco.SendTarget.instPlain : Plain Pt.disco.SendTarget := {}
instance Pt.disco.DiscoError.instPlain : Plain Pt.disco.DiscoError := {}
namespace Pt.disco.DiscoError
deriving instance ReflBEq, LawfulBEq for Pt.disco.DiscoError
end Pt.disco.DiscoError

instance Pt.disco.PeerPathCore.instRep : Rep _root_.disco.PeerPathCore Addr where
  rel H F x a := ∃ (c : Pt.disco.PeerPathCore) (t : Loc → Nat), H.at _ a c ∧ F a.loc ∧ t a.loc = 0 ∧ x.timings = c.timings ∧ x.clock_ms = c.clock_ms ∧ x.net_gen = c.net_gen ∧ x.derp_region = c.derp_region ∧ x.probe_cursor = c.probe_cursor ∧ x.last_cmm_ms = c.last_cmm_ms ∧ x.best = c.best ∧ x.best_rtt_ms = c.best_rtt_ms ∧ x.trust_until_ms = c.trust_until_ms ∧ x.last_pong_ms = c.last_pong_ms ∧ x.last_full_ping_ms = c.last_full_ping_ms ∧ x.last_tx_ms = c.last_tx_ms ∧ x.need_probe = c.need_probe ∧ x.announced = c.announced ∧ Rep.rel H (F.Part t 1) x.endpoints c.endpoints ∧ Rep.rel H (F.Part t 2) x.tx_queue c.tx_queue ∧ Rep.rel H (F.Part t 3) x.in_flight c.in_flight
  mono h := fun ⟨c, t, h0, h1, ht, p0, p1, p2, p3, p6, p7, p9, p10, p11, p12, p13, p14, p15, p16, r4, r5, r8⟩ => ⟨c, t, h0, h _ h1, ht, p0, p1, p2, p3, p6, p7, p9, p10, p11, p12, p13, p14, p15, p16, Rep.mono (fun l hl => ⟨h l hl.1, hl.2⟩) r4, Rep.mono (fun l hl => ⟨h l hl.1, hl.2⟩) r5, Rep.mono (fun l hl => ⟨h l hl.1, hl.2⟩) r8⟩
  frame h := fun ⟨c, t, h0, h1, ht, p0, p1, p2, p3, p6, p7, p9, p10, p11, p12, p13, p14, p15, p16, r4, r5, r8⟩ => ⟨c, t, (h _ h1).trans h0, h1, ht, p0, p1, p2, p3, p6, p7, p9, p10, p11, p12, p13, p14, p15, p16, Rep.frame (fun l hl => h l hl.1) r4, Rep.frame (fun l hl => h l hl.1) r5, Rep.frame (fun l hl => h l hl.1) r8⟩
theorem Pt.disco.PeerPathCore.open {H : Heap} {F : Locs} {x : _root_.disco.PeerPathCore} {a : Addr} (h : H.rep F x a) :
    ∃ (c : Pt.disco.PeerPathCore) (t : Loc → Nat), H.Has F ∧ H.at _ a c ∧ F a.loc ∧ t a.loc = 0 ∧ x.timings = c.timings ∧ x.clock_ms = c.clock_ms ∧ x.net_gen = c.net_gen ∧ x.derp_region = c.derp_region ∧ x.probe_cursor = c.probe_cursor ∧ x.last_cmm_ms = c.last_cmm_ms ∧ x.best = c.best ∧ x.best_rtt_ms = c.best_rtt_ms ∧ x.trust_until_ms = c.trust_until_ms ∧ x.last_pong_ms = c.last_pong_ms ∧ x.last_full_ping_ms = c.last_full_ping_ms ∧ x.last_tx_ms = c.last_tx_ms ∧ x.need_probe = c.need_probe ∧ x.announced = c.announced ∧ H.rep (F.Part t 1) x.endpoints c.endpoints ∧ H.rep (F.Part t 2) x.tx_queue c.tx_queue ∧ H.rep (F.Part t 3) x.in_flight c.in_flight := by
  obtain ⟨c, t, h0, h1, ht, p0, p1, p2, p3, p6, p7, p9, p10, p11, p12, p13, p14, p15, p16, r4, r5, r8⟩ := h.rel
  exact ⟨c, t, h.dom, h0, h1, ht, p0, p1, p2, p3, p6, p7, p9, p10, p11, p12, p13, p14, p15, p16, ⟨r4, fun l hl => h.dom l hl.1⟩, ⟨r5, fun l hl => h.dom l hl.1⟩, ⟨r8, fun l hl => h.dom l hl.1⟩⟩
theorem Pt.disco.PeerPathCore.close {H : Heap} {F : Locs} {x : _root_.disco.PeerPathCore} {a : Addr} {t : Loc → Nat} {c : Pt.disco.PeerPathCore} (h0 : H.at _ a c)
    (r4 : H.rep (F.Part t 1) x.endpoints c.endpoints) (r5 : H.rep (F.Part t 2) x.tx_queue c.tx_queue) (r8 : H.rep (F.Part t 3) x.in_flight c.in_flight) (p0 : x.timings = c.timings) (p1 : x.clock_ms = c.clock_ms) (p2 : x.net_gen = c.net_gen) (p3 : x.derp_region = c.derp_region) (p6 : x.probe_cursor = c.probe_cursor) (p7 : x.last_cmm_ms = c.last_cmm_ms) (p9 : x.best = c.best) (p10 : x.best_rtt_ms = c.best_rtt_ms) (p11 : x.trust_until_ms = c.trust_until_ms) (p12 : x.last_pong_ms = c.last_pong_ms) (p13 : x.last_full_ping_ms = c.last_full_ping_ms) (p14 : x.last_tx_ms = c.last_tx_ms) (p15 : x.need_probe = c.need_probe) (p16 : x.announced = c.announced)
    (h1 : F a.loc) (ht : t a.loc = 0) (hF : H.Has F) : H.rep F x a :=
  ⟨⟨c, t, h0, h1, ht, p0, p1, p2, p3, p6, p7, p9, p10, p11, p12, p13, p14, p15, p16, r4.rel, r5.rel, r8.rel⟩, hF⟩
theorem Pt.disco.PeerPathCore.close1 {H : Heap} {F : Locs} {x : _root_.disco.PeerPathCore} {a : Addr} {G : Locs} {t : Loc → Nat} {c : Pt.disco.PeerPathCore} (h0 : H.at _ a c)
    (r5 : H.rep (F.Part t 2) x.tx_queue c.tx_queue) (r8 : H.rep (F.Part t 3) x.in_flight c.in_flight) (r4 : H.rep G x.endpoints c.endpoints) (p0 : x.timings = c.timings) (p1 : x.clock_ms = c.clock_ms) (p2 : x.net_gen = c.net_gen) (p3 : x.derp_region = c.derp_region) (p6 : x.probe_cursor = c.probe_cursor) (p7 : x.last_cmm_ms = c.last_cmm_ms) (p9 : x.best = c.best) (p10 : x.best_rtt_ms = c.best_rtt_ms) (p11 : x.trust_until_ms = c.trust_until_ms) (p12 : x.last_pong_ms = c.last_pong_ms) (p13 : x.last_full_ping_ms = c.last_full_ping_ms) (p14 : x.last_tx_ms = c.last_tx_ms) (p15 : x.need_probe = c.need_probe) (p16 : x.announced = c.announced)
    (h1 : F a.loc) (ht : t a.loc = 0) (hd : G.Disj F) (hF : H.Has F) : H.rep (F.or G) x a :=
  ⟨⟨c, F.retag t 1, h0, .inl h1, (by unfold Locs.retag; rw [if_pos h1]; exact ht), p0, p1, p2, p3, p6, p7, p9, p10, p11, p12, p13, p14, p15, p16, Rep.mono (fun _ => Locs.retag_new hd) r4.rel, Rep.mono (fun _ => Locs.retag_old) r5.rel, Rep.mono (fun _ => Locs.retag_old) r8.rel⟩,
    fun l h => h.elim (hF l) (r4.dom l)⟩
theorem Pt.disco.PeerPathCore.close2 {H : Heap} {F : Locs} {x : _root_.disco.PeerPathCore} {a : Addr} {G : Locs} {t : Loc → Nat} {c : Pt.disco.PeerPathCore} (h0 : H.at _ a c)
    (r4 : H.rep (F.Part t 1) x.endpoints c.endpoints) (r8 : H.rep (F.Part t 3) x.in_flight c.in_flight) (r5 : H.rep G x.tx_queue c.tx_queue) (p0 : x.timings = c.timings) (p1 : x.clock_ms = c.clock_ms) (p2 : x.net_gen = c.net_gen) (p3 : x.derp_region = c.derp_region) (p6 : x.probe_cursor = c.probe_cursor) (p7 : x.last_cmm_ms = c.last_cmm_ms) (p9 : x.best = c.best) (p10 : x.best_rtt_ms = c.best_rtt_ms) (p11 : x.trust_until_ms = c.trust_until_ms) (p12 : x.last_pong_ms = c.last_pong_ms) (p13 : x.last_full_ping_ms = c.last_full_ping_ms) (p14 : x.last_tx_ms = c.last_tx_ms) (p15 : x.need_probe = c.need_probe) (p16 : x.announced = c.announced)
    (h1 : F a.loc) (ht : t a.loc = 0) (hd : G.Disj F) (hF : H.Has F) : H.rep (F.or G) x a :=
  ⟨⟨c, F.retag t 2, h0, .inl h1, (by unfold Locs.retag; rw [if_pos h1]; exact ht), p0, p1, p2, p3, p6, p7, p9, p10, p11, p12, p13, p14, p15, p16, Rep.mono (fun _ => Locs.retag_old) r4.rel, Rep.mono (fun _ => Locs.retag_new hd) r5.rel, Rep.mono (fun _ => Locs.retag_old) r8.rel⟩,
    fun l h => h.elim (hF l) (r5.dom l)⟩
theorem Pt.disco.PeerPathCore.close3 {H : Heap} {F : Locs} {x : _root_.disco.PeerPathCore} {a : Addr} {G : Locs} {t : Loc → Nat} {c : Pt.disco.PeerPathCore} (h0 : H.at _ a c)
    (r4 : H.rep (F.Part t 1) x.endpoints c.endpoints) (r5 : H.rep (F.Part t 2) x.tx_queue c.tx_queue) (r8 : H.rep G x.in_flight c.in_flight) (p0 : x.timings = c.timings) (p1 : x.clock_ms = c.clock_ms) (p2 : x.net_gen = c.net_gen) (p3 : x.derp_region = c.derp_region) (p6 : x.probe_cursor = c.probe_cursor) (p7 : x.last_cmm_ms = c.last_cmm_ms) (p9 : x.best = c.best) (p10 : x.best_rtt_ms = c.best_rtt_ms) (p11 : x.trust_until_ms = c.trust_until_ms) (p12 : x.last_pong_ms = c.last_pong_ms) (p13 : x.last_full_ping_ms = c.last_full_ping_ms) (p14 : x.last_tx_ms = c.last_tx_ms) (p15 : x.need_probe = c.need_probe) (p16 : x.announced = c.announced)
    (h1 : F a.loc) (ht : t a.loc = 0) (hd : G.Disj F) (hF : H.Has F) : H.rep (F.or G) x a :=
  ⟨⟨c, F.retag t 3, h0, .inl h1, (by unfold Locs.retag; rw [if_pos h1]; exact ht), p0, p1, p2, p3, p6, p7, p9, p10, p11, p12, p13, p14, p15, p16, Rep.mono (fun _ => Locs.retag_old) r4.rel, Rep.mono (fun _ => Locs.retag_old) r5.rel, Rep.mono (fun _ => Locs.retag_new hd) r8.rel⟩,
    fun l h => h.elim (hF l) (r8.dom l)⟩
open Classical in
theorem Pt.disco.PeerPathCore.closeNew {H : Heap} {x : _root_.disco.PeerPathCore} {a : Addr} {G4 G5 G8 : Locs} {c : Pt.disco.PeerPathCore} (h0 : H.at _ a c)
    (r4 : H.rep G4 x.endpoints c.endpoints) (r5 : H.rep G5 x.tx_queue c.tx_queue) (r8 : H.rep G8 x.in_flight c.in_flight) (p0 : x.timings = c.timings) (p1 : x.clock_ms = c.clock_ms) (p2 : x.net_gen = c.net_gen) (p3 : x.derp_region = c.derp_region) (p6 : x.probe_cursor = c.probe_cursor) (p7 : x.last_cmm_ms = c.last_cmm_ms) (p9 : x.best = c.best) (p10 : x.best_rtt_ms = c.best_rtt_ms) (p11 : x.trust_until_ms = c.trust_until_ms) (p12 : x.last_pong_ms = c.last_pong_ms) (p13 : x.last_full_ping_ms = c.last_full_ping_ms) (p14 : x.last_tx_ms = c.last_tx_ms) (p15 : x.need_probe = c.need_probe) (p16 : x.announced = c.announced)
    (e4 : (Locs.one a).Disj G4) (e5 : (Locs.one a).Disj G5) (e8 : (Locs.one a).Disj G8) (d4_5 : G4.Disj G5) (d4_8 : G4.Disj G8) (d5_8 : G5.Disj G8) : H.rep ((Locs.one a).or (G4.or (G5.or G8))) x a :=
  ⟨⟨c, fun l => if l = a.loc then 0 else if G4 l then 1 else if G5 l then 2 else if G8 l then 3 else 0, h0, .inl rfl, if_pos rfl, p0, p1, p2, p3, p6, p7, p9, p10, p11, p12, p13, p14, p15, p16, Rep.mono (fun l h => ⟨.inr (.inl h), (if_neg (fun e => e4 l e h)).trans <| if_pos h⟩) r4.rel, Rep.mono (fun l h => ⟨.inr (.inr (.inl h)), (if_neg (fun e => e5 l e h)).trans <| (if_neg (fun g => d4_5 l g h)).trans <| if_pos h⟩) r5.rel, Rep.mono (fun l h => ⟨.inr (.inr (.inr h)), (if_neg (fun e => e8 l e h)).trans <| (if_neg (fun g => d4_8 l g h)).trans <| (if_neg (fun g => d5_8 l g h)).trans <| if_pos h⟩) r8.rel⟩,
    fun l h => by
      rcases h with h | h | h | h
      · cases h; unfold Heap.at at h0; rw [h0]; exact Option.some_ne_none _
      · exact r4.dom l h
      · exact r5.dom l h
      · exact r8.dom l h⟩
macro_rules | `(tactic| pobj_open $h) => `(tactic| replace $h := Pt.disco.PeerPathCore.open $h)
macro "pclose_disco_PeerPathCore" : tactic => `(tactic| first
  | exact Pt.disco.PeerPathCore.close (by assumption) (by prep) (by prep) (by prep) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by assumption) (by assumption) (by assumption)
  | exact Pt.disco.PeerPathCore.close1 (by assumption) (by prep) (by prep) (by prep) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by assumption) (by assumption) (by heap_disj) (by assumption)
  | exact Pt.disco.PeerPathCore.close2 (by assumption) (by prep) (by prep) (by prep) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by assumption) (by assumption) (by heap_disj) (by assumption)
  | exact Pt.disco.PeerPathCore.close3 (by assumption) (by prep) (by prep) (by prep) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by assumption) (by assumption) (by heap_disj) (by assumption)
  | exact Pt.disco.PeerPathCore.closeNew (by assumption) (by prep) (by prep) (by prep) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by first | rfl | assumption | (symm; assumption) | (dsimp only; congr 1 <;> first | rfl | assumption) | peq) (by heap_disj) (by heap_disj) (by heap_disj) (by heap_disj) (by heap_disj) (by heap_disj))

instance Pt.disco.PathAction.instRep : Rep _root_.disco.PathAction Pt.disco.PathAction where
  rel H F x y := match x, y with
    | .SendPing x0 x1, .SendPing y0 y1 => x0 = y0 ∧ Rep.rel H F x1 y1
    | .SendPong x0 x1 x2, .SendPong y0 y1 y2 => x0 = y0 ∧ Rep.rel H F x1 y1 ∧ x2 = y2
    | .SendCallMeMaybe x0, .SendCallMeMaybe y0 => x0 = y0
    | .SetBestPath x0, .SetBestPath y0 => x0 = y0
    | _, _ => False
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1⟩ => ⟨h0, Rep.mono h h1⟩
      | exact fun ⟨h0, h1, h2⟩ => ⟨h0, Rep.mono h h1, h2⟩
      | exact fun h0 => h0
      | exact fun h0 => h0
      | exact fun h => h.elim
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1⟩ => ⟨h0, Rep.frame h h1⟩
      | exact fun ⟨h0, h1, h2⟩ => ⟨h0, Rep.frame h h1, h2⟩
      | exact fun h0 => h0
      | exact fun h0 => h0
      | exact fun h => h.elim
theorem Pt.disco.PathAction.SendPing.inv {H : Heap} {F : Locs} {x0 : _root_.disco.SendTarget} {y0 : _} {x1 : Pion.Bytes} {y1 : _} (h : H.rep F (_root_.disco.PathAction.SendPing x0 x1) (Pt.disco.PathAction.SendPing y0 y1)) : x0 = y0 ∧ H.rep F x1 y1 := by
  have ⟨h0, h1⟩ := h.rel
  exact ⟨h0, ⟨h1, h.dom⟩⟩
theorem Pt.disco.PathAction.SendPing.make {H : Heap} {F1 : Locs} {x0 : _root_.disco.SendTarget} {y0 : _} {x1 : Pion.Bytes} {y1 : _} (h0 : x0 = y0) (h1 : H.rep F1 x1 y1) : H.rep F1 (_root_.disco.PathAction.SendPing x0 x1) (Pt.disco.PathAction.SendPing y0 y1) := by
  refine ⟨⟨h0, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h1.rel⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h1.dom l h
macro "pclose_disco_PathAction_SendPing" : tactic => `(tactic| exact Pt.disco.PathAction.SendPing.make (by peq) (by prep))
theorem Pt.disco.PathAction.SendPong.inv {H : Heap} {F : Locs} {x0 : _root_.disco.SendTarget} {y0 : _} {x1 : Pion.Bytes} {y1 : _} {x2 : _root_.netaddr.SocketAddr} {y2 : _} (h : H.rep F (_root_.disco.PathAction.SendPong x0 x1 x2) (Pt.disco.PathAction.SendPong y0 y1 y2)) : x0 = y0 ∧ H.rep F x1 y1 ∧ x2 = y2 := by
  have ⟨h0, h1, h2⟩ := h.rel
  exact ⟨h0, ⟨h1, h.dom⟩, h2⟩
theorem Pt.disco.PathAction.SendPong.make {H : Heap} {F1 : Locs} {x0 : _root_.disco.SendTarget} {y0 : _} {x1 : Pion.Bytes} {y1 : _} {x2 : _root_.netaddr.SocketAddr} {y2 : _} (h0 : x0 = y0) (h1 : H.rep F1 x1 y1) (h2 : x2 = y2) : H.rep F1 (_root_.disco.PathAction.SendPong x0 x1 x2) (Pt.disco.PathAction.SendPong y0 y1 y2) := by
  refine ⟨⟨h0, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h1.rel, h2⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h1.dom l h
macro "pclose_disco_PathAction_SendPong" : tactic => `(tactic| exact Pt.disco.PathAction.SendPong.make (by peq) (by prep) (by peq))
theorem Pt.disco.PathAction.SendCallMeMaybe.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.I32} {y0 : _} (h : H.rep F (_root_.disco.PathAction.SendCallMeMaybe x0) (Pt.disco.PathAction.SendCallMeMaybe y0)) : x0 = y0 := by
  have h0 := h.rel
  exact h0
theorem Pt.disco.PathAction.SendCallMeMaybe.make {H : Heap}  {x0 : Aeneas.Std.I32} {y0 : _} (h0 : x0 = y0) : H.rep .none (_root_.disco.PathAction.SendCallMeMaybe x0) (Pt.disco.PathAction.SendCallMeMaybe y0) := by
  refine ⟨h0, ?_⟩
  exact fun _ h => h.elim
macro "pclose_disco_PathAction_SendCallMeMaybe" : tactic => `(tactic| exact Pt.disco.PathAction.SendCallMeMaybe.make (by peq))
theorem Pt.disco.PathAction.SetBestPath.inv {H : Heap} {F : Locs} {x0 : _root_.disco.PeerPathStatus} {y0 : _} (h : H.rep F (_root_.disco.PathAction.SetBestPath x0) (Pt.disco.PathAction.SetBestPath y0)) : x0 = y0 := by
  have h0 := h.rel
  exact h0
theorem Pt.disco.PathAction.SetBestPath.make {H : Heap}  {x0 : _root_.disco.PeerPathStatus} {y0 : _} (h0 : x0 = y0) : H.rep .none (_root_.disco.PathAction.SetBestPath x0) (Pt.disco.PathAction.SetBestPath y0) := by
  refine ⟨h0, ?_⟩
  exact fun _ h => h.elim
macro "pclose_disco_PathAction_SetBestPath" : tactic => `(tactic| exact Pt.disco.PathAction.SetBestPath.make (by peq))

instance Pt.disco.PathEvent.instRep : Rep _root_.disco.PathEvent Pt.disco.PathEvent where
  rel H F x y := match x, y with
    | .Tick, .Tick => True
    | .NetworkGeneration x0, .NetworkGeneration y0 => x0 = y0
    | .SetDerpRegion x0, .SetDerpRegion y0 => x0 = y0
    | .EndpointsFromNetmap x0, .EndpointsFromNetmap y0 => Rep.rel H F x0 y0
    | .RxPing x0 x1 x2, .RxPing y0 y1 y2 => x0 = y0 ∧ x1 = y1 ∧ Rep.rel H F x2 y2
    | .RxPong x0 x1 x2 x3, .RxPong y0 y1 y2 y3 => x0 = y0 ∧ x1 = y1 ∧ Rep.rel H F x2 y2 ∧ x3 = y3
    | .RxCallMeMaybe x0 x1, .RxCallMeMaybe y0 y1 => x0 = y0 ∧ Rep.rel H F x1 y1
    | .RxWireGuardData x0, .RxWireGuardData y0 => x0 = y0
    | .TxActivity, .TxActivity => True
    | _, _ => False
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun _ => trivial
      | exact fun h0 => h0
      | exact fun h0 => h0
      | exact fun h0 => Rep.mono h h0
      | exact fun ⟨h0, h1, h2⟩ => ⟨h0, h1, Rep.mono h h2⟩
      | exact fun ⟨h0, h1, h2, h3⟩ => ⟨h0, h1, Rep.mono h h2, h3⟩
      | exact fun ⟨h0, h1⟩ => ⟨h0, Rep.mono h h1⟩
      | exact fun h0 => h0
      | exact fun _ => trivial
      | exact fun h => h.elim
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun _ => trivial
      | exact fun h0 => h0
      | exact fun h0 => h0
      | exact fun h0 => Rep.frame h h0
      | exact fun ⟨h0, h1, h2⟩ => ⟨h0, h1, Rep.frame h h2⟩
      | exact fun ⟨h0, h1, h2, h3⟩ => ⟨h0, h1, Rep.frame h h2, h3⟩
      | exact fun ⟨h0, h1⟩ => ⟨h0, Rep.frame h h1⟩
      | exact fun h0 => h0
      | exact fun _ => trivial
      | exact fun h => h.elim
theorem Pt.disco.PathEvent.Tick.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.disco.PathEvent.Tick ) (Pt.disco.PathEvent.Tick )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.disco.PathEvent.Tick.make {H : Heap}    : H.rep .none (_root_.disco.PathEvent.Tick ) (Pt.disco.PathEvent.Tick ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_disco_PathEvent_Tick" : tactic => `(tactic| exact Pt.disco.PathEvent.Tick.make)
theorem Pt.disco.PathEvent.NetworkGeneration.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.I32} {y0 : _} (h : H.rep F (_root_.disco.PathEvent.NetworkGeneration x0) (Pt.disco.PathEvent.NetworkGeneration y0)) : x0 = y0 := by
  have h0 := h.rel
  exact h0
theorem Pt.disco.PathEvent.NetworkGeneration.make {H : Heap}  {x0 : Aeneas.Std.I32} {y0 : _} (h0 : x0 = y0) : H.rep .none (_root_.disco.PathEvent.NetworkGeneration x0) (Pt.disco.PathEvent.NetworkGeneration y0) := by
  refine ⟨h0, ?_⟩
  exact fun _ h => h.elim
macro "pclose_disco_PathEvent_NetworkGeneration" : tactic => `(tactic| exact Pt.disco.PathEvent.NetworkGeneration.make (by peq))
theorem Pt.disco.PathEvent.SetDerpRegion.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.I32} {y0 : _} (h : H.rep F (_root_.disco.PathEvent.SetDerpRegion x0) (Pt.disco.PathEvent.SetDerpRegion y0)) : x0 = y0 := by
  have h0 := h.rel
  exact h0
theorem Pt.disco.PathEvent.SetDerpRegion.make {H : Heap}  {x0 : Aeneas.Std.I32} {y0 : _} (h0 : x0 = y0) : H.rep .none (_root_.disco.PathEvent.SetDerpRegion x0) (Pt.disco.PathEvent.SetDerpRegion y0) := by
  refine ⟨h0, ?_⟩
  exact fun _ h => h.elim
macro "pclose_disco_PathEvent_SetDerpRegion" : tactic => `(tactic| exact Pt.disco.PathEvent.SetDerpRegion.make (by peq))
theorem Pt.disco.PathEvent.EndpointsFromNetmap.inv {H : Heap} {F : Locs} {x0 : (Pion.Array _root_.netaddr.SocketAddr)} {y0 : _} (h : H.rep F (_root_.disco.PathEvent.EndpointsFromNetmap x0) (Pt.disco.PathEvent.EndpointsFromNetmap y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.disco.PathEvent.EndpointsFromNetmap.make {H : Heap} {F0 : Locs} {x0 : (Pion.Array _root_.netaddr.SocketAddr)} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.disco.PathEvent.EndpointsFromNetmap x0) (Pt.disco.PathEvent.EndpointsFromNetmap y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_disco_PathEvent_EndpointsFromNetmap" : tactic => `(tactic| exact Pt.disco.PathEvent.EndpointsFromNetmap.make (by prep))
theorem Pt.disco.PathEvent.RxPing.inv {H : Heap} {F : Locs} {x0 : _root_.disco.RxVia} {y0 : _} {x1 : _root_.netaddr.SocketAddr} {y1 : _} {x2 : Pion.Bytes} {y2 : _} (h : H.rep F (_root_.disco.PathEvent.RxPing x0 x1 x2) (Pt.disco.PathEvent.RxPing y0 y1 y2)) : x0 = y0 ∧ x1 = y1 ∧ H.rep F x2 y2 := by
  have ⟨h0, h1, h2⟩ := h.rel
  exact ⟨h0, h1, ⟨h2, h.dom⟩⟩
theorem Pt.disco.PathEvent.RxPing.make {H : Heap} {F2 : Locs} {x0 : _root_.disco.RxVia} {y0 : _} {x1 : _root_.netaddr.SocketAddr} {y1 : _} {x2 : Pion.Bytes} {y2 : _} (h0 : x0 = y0) (h1 : x1 = y1) (h2 : H.rep F2 x2 y2) : H.rep F2 (_root_.disco.PathEvent.RxPing x0 x1 x2) (Pt.disco.PathEvent.RxPing y0 y1 y2) := by
  refine ⟨⟨h0, h1, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h2.rel⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h2.dom l h
macro "pclose_disco_PathEvent_RxPing" : tactic => `(tactic| exact Pt.disco.PathEvent.RxPing.make (by peq) (by peq) (by prep))
theorem Pt.disco.PathEvent.RxPong.inv {H : Heap} {F : Locs} {x0 : _root_.disco.RxVia} {y0 : _} {x1 : (Option _root_.netaddr.SocketAddr)} {y1 : _} {x2 : Pion.Bytes} {y2 : _} {x3 : _root_.netaddr.SocketAddr} {y3 : _} (h : H.rep F (_root_.disco.PathEvent.RxPong x0 x1 x2 x3) (Pt.disco.PathEvent.RxPong y0 y1 y2 y3)) : x0 = y0 ∧ x1 = y1 ∧ H.rep F x2 y2 ∧ x3 = y3 := by
  have ⟨h0, h1, h2, h3⟩ := h.rel
  exact ⟨h0, h1, ⟨h2, h.dom⟩, h3⟩
theorem Pt.disco.PathEvent.RxPong.make {H : Heap} {F2 : Locs} {x0 : _root_.disco.RxVia} {y0 : _} {x1 : (Option _root_.netaddr.SocketAddr)} {y1 : _} {x2 : Pion.Bytes} {y2 : _} {x3 : _root_.netaddr.SocketAddr} {y3 : _} (h0 : x0 = y0) (h1 : x1 = y1) (h2 : H.rep F2 x2 y2) (h3 : x3 = y3) : H.rep F2 (_root_.disco.PathEvent.RxPong x0 x1 x2 x3) (Pt.disco.PathEvent.RxPong y0 y1 y2 y3) := by
  refine ⟨⟨h0, h1, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h2.rel, h3⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h2.dom l h
macro "pclose_disco_PathEvent_RxPong" : tactic => `(tactic| exact Pt.disco.PathEvent.RxPong.make (by peq) (by peq) (by prep) (by peq))
theorem Pt.disco.PathEvent.RxCallMeMaybe.inv {H : Heap} {F : Locs} {x0 : Bool} {y0 : _} {x1 : (Pion.Array _root_.netaddr.SocketAddr)} {y1 : _} (h : H.rep F (_root_.disco.PathEvent.RxCallMeMaybe x0 x1) (Pt.disco.PathEvent.RxCallMeMaybe y0 y1)) : x0 = y0 ∧ H.rep F x1 y1 := by
  have ⟨h0, h1⟩ := h.rel
  exact ⟨h0, ⟨h1, h.dom⟩⟩
theorem Pt.disco.PathEvent.RxCallMeMaybe.make {H : Heap} {F1 : Locs} {x0 : Bool} {y0 : _} {x1 : (Pion.Array _root_.netaddr.SocketAddr)} {y1 : _} (h0 : x0 = y0) (h1 : H.rep F1 x1 y1) : H.rep F1 (_root_.disco.PathEvent.RxCallMeMaybe x0 x1) (Pt.disco.PathEvent.RxCallMeMaybe y0 y1) := by
  refine ⟨⟨h0, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h1.rel⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h1.dom l h
macro "pclose_disco_PathEvent_RxCallMeMaybe" : tactic => `(tactic| exact Pt.disco.PathEvent.RxCallMeMaybe.make (by peq) (by prep))
theorem Pt.disco.PathEvent.RxWireGuardData.inv {H : Heap} {F : Locs} {x0 : _root_.netaddr.SocketAddr} {y0 : _} (h : H.rep F (_root_.disco.PathEvent.RxWireGuardData x0) (Pt.disco.PathEvent.RxWireGuardData y0)) : x0 = y0 := by
  have h0 := h.rel
  exact h0
theorem Pt.disco.PathEvent.RxWireGuardData.make {H : Heap}  {x0 : _root_.netaddr.SocketAddr} {y0 : _} (h0 : x0 = y0) : H.rep .none (_root_.disco.PathEvent.RxWireGuardData x0) (Pt.disco.PathEvent.RxWireGuardData y0) := by
  refine ⟨h0, ?_⟩
  exact fun _ h => h.elim
macro "pclose_disco_PathEvent_RxWireGuardData" : tactic => `(tactic| exact Pt.disco.PathEvent.RxWireGuardData.make (by peq))
theorem Pt.disco.PathEvent.TxActivity.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.disco.PathEvent.TxActivity ) (Pt.disco.PathEvent.TxActivity )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.disco.PathEvent.TxActivity.make {H : Heap}    : H.rep .none (_root_.disco.PathEvent.TxActivity ) (Pt.disco.PathEvent.TxActivity ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_disco_PathEvent_TxActivity" : tactic => `(tactic| exact Pt.disco.PathEvent.TxActivity.make)

instance Pt.disco.Message.instRep : Rep _root_.disco.Message Pt.disco.Message where
  rel H F x y := match x, y with
    | .Ping x0 x1 x2, .Ping y0 y1 y2 => Rep.rel H F x0 y0 ∧ Rep.rel H F x1 y1 ∧ x2 = y2
    | .Pong x0 x1, .Pong y0 y1 => Rep.rel H F x0 y0 ∧ x1 = y1
    | .CallMeMaybe x0, .CallMeMaybe y0 => Rep.rel H F x0 y0
    | .Unknown x0 x1, .Unknown y0 y1 => x0 = y0 ∧ x1 = y1
    | _, _ => False
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2⟩ => ⟨Rep.mono h h0, Rep.mono h h1, h2⟩
      | exact fun ⟨h0, h1⟩ => ⟨Rep.mono h h0, h1⟩
      | exact fun h0 => Rep.mono h h0
      | exact fun ⟨h0, h1⟩ => ⟨h0, h1⟩
      | exact fun h => h.elim
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun ⟨h0, h1, h2⟩ => ⟨Rep.frame h h0, Rep.frame h h1, h2⟩
      | exact fun ⟨h0, h1⟩ => ⟨Rep.frame h h0, h1⟩
      | exact fun h0 => Rep.frame h h0
      | exact fun ⟨h0, h1⟩ => ⟨h0, h1⟩
      | exact fun h => h.elim
theorem Pt.disco.Message.Ping.inv {H : Heap} {F : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : (Option Pion.Bytes)} {y1 : _} {x2 : Aeneas.Std.I32} {y2 : _} (h : H.rep F (_root_.disco.Message.Ping x0 x1 x2) (Pt.disco.Message.Ping y0 y1 y2)) : H.rep F x0 y0 ∧ H.rep F x1 y1 ∧ x2 = y2 := by
  have ⟨h0, h1, h2⟩ := h.rel
  exact ⟨⟨h0, h.dom⟩, ⟨h1, h.dom⟩, h2⟩
theorem Pt.disco.Message.Ping.make {H : Heap} {F0 F1 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : (Option Pion.Bytes)} {y1 : _} {x2 : Aeneas.Std.I32} {y2 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (h2 : x2 = y2) : H.rep (F0.or F1) (_root_.disco.Message.Ping x0 x1 x2) (Pt.disco.Message.Ping y0 y1 y2) := by
  refine ⟨⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h1.rel, h2⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    repeat' first | exact h0.dom l h | exact h1.dom l h | rcases h with h | h
macro "pclose_disco_Message_Ping" : tactic => `(tactic| exact Pt.disco.Message.Ping.make (by prep) (by prep) (by peq))
theorem Pt.disco.Message.Pong.inv {H : Heap} {F : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : _root_.netaddr.SocketAddr} {y1 : _} (h : H.rep F (_root_.disco.Message.Pong x0 x1) (Pt.disco.Message.Pong y0 y1)) : H.rep F x0 y0 ∧ x1 = y1 := by
  have ⟨h0, h1⟩ := h.rel
  exact ⟨⟨h0, h.dom⟩, h1⟩
theorem Pt.disco.Message.Pong.make {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : _root_.netaddr.SocketAddr} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : x1 = y1) : H.rep F0 (_root_.disco.Message.Pong x0 x1) (Pt.disco.Message.Pong y0 y1) := by
  refine ⟨⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, h1⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_disco_Message_Pong" : tactic => `(tactic| exact Pt.disco.Message.Pong.make (by prep) (by peq))
theorem Pt.disco.Message.CallMeMaybe.inv {H : Heap} {F : Locs} {x0 : (Pion.Array _root_.netaddr.SocketAddr)} {y0 : _} (h : H.rep F (_root_.disco.Message.CallMeMaybe x0) (Pt.disco.Message.CallMeMaybe y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.disco.Message.CallMeMaybe.make {H : Heap} {F0 : Locs} {x0 : (Pion.Array _root_.netaddr.SocketAddr)} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.disco.Message.CallMeMaybe x0) (Pt.disco.Message.CallMeMaybe y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_disco_Message_CallMeMaybe" : tactic => `(tactic| exact Pt.disco.Message.CallMeMaybe.make (by prep))
theorem Pt.disco.Message.Unknown.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.U8} {y0 : _} {x1 : Aeneas.Std.U8} {y1 : _} (h : H.rep F (_root_.disco.Message.Unknown x0 x1) (Pt.disco.Message.Unknown y0 y1)) : x0 = y0 ∧ x1 = y1 := by
  have ⟨h0, h1⟩ := h.rel
  exact ⟨h0, h1⟩
theorem Pt.disco.Message.Unknown.make {H : Heap}  {x0 : Aeneas.Std.U8} {y0 : _} {x1 : Aeneas.Std.U8} {y1 : _} (h0 : x0 = y0) (h1 : x1 = y1) : H.rep .none (_root_.disco.Message.Unknown x0 x1) (Pt.disco.Message.Unknown y0 y1) := by
  refine ⟨⟨h0, h1⟩, ?_⟩
  exact fun _ h => h.elim
macro "pclose_disco_Message_Unknown" : tactic => `(tactic| exact Pt.disco.Message.Unknown.make (by peq) (by peq))
