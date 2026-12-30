import Reps.Wireguard
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.wireguard.rotation_sources.ref {H : Heap} {x0 : _root_.wireguard.Rotation} {x1 : Bool}   :
    Refines Γ H (_root_.wireguard.rotation_sources x0 x1) (Px.wireguard.rotation_sources x0 x1) (Ok .none .none H) := by
  unfold _root_.wireguard.rotation_sources Px.wireguard.rotation_sources; prefine
theorem _root_.Px.wireguard.session_alive.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.wireguard.session_alive x0 x1) (Px.wireguard.session_alive x0 x1) (Ok .none .none H) := by
  unfold _root_.wireguard.session_alive Px.wireguard.session_alive; prefine
theorem _root_.Px.wireguard.ReplayWindow.new.ref {H : Heap}    :
    Refines Γ H (_root_.wireguard.ReplayWindow.new) (Px.wireguard.ReplayWindow.new) (Ok .none .none H) := by
  unfold _root_.wireguard.ReplayWindow.new Px.wireguard.ReplayWindow.new; prefine
theorem _root_.Px.wireguard.ReplayWindow.highest.ref {H : Heap} {F0 : Locs} {x0 : _root_.wireguard.ReplayWindow} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.wireguard.ReplayWindow.highest x0) (Px.wireguard.ReplayWindow.highest y0) (Ok .none .none H) := by
  unfold _root_.wireguard.ReplayWindow.highest Px.wireguard.ReplayWindow.highest; prefine
theorem _root_.Px.wireguard.reject_after_messages.ref {H : Heap}    :
    Refines Γ H (_root_.wireguard.reject_after_messages) (Px.wireguard.reject_after_messages) (Ok .none .none H) := by
  unfold _root_.wireguard.reject_after_messages Px.wireguard.reject_after_messages; prefine
theorem _root_.Px.wireguard.next_send_counter.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.wireguard.next_send_counter x0) (Px.wireguard.next_send_counter x0) (Ok .none .none H) := by
  unfold _root_.wireguard.next_send_counter Px.wireguard.next_send_counter; prefine
theorem _root_.Px.wireguard.replay_slot.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.wireguard.replay_slot x0) (Px.wireguard.replay_slot x0) (Ok .none .none H) := by
  unfold _root_.wireguard.replay_slot Px.wireguard.replay_slot; prefine
theorem _root_.Px.wireguard.replay_bit.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.wireguard.replay_bit x0) (Px.wireguard.replay_bit x0) (Ok .none .none H) := by
  unfold _root_.wireguard.replay_bit Px.wireguard.replay_bit; prefine
theorem _root_.Px.wireguard.ReplayWindow.can_accept.ref {H : Heap} {F0 : Locs} {x0 : _root_.wireguard.ReplayWindow} {y0 : _} {x1 : Aeneas.Std.U64} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.wireguard.ReplayWindow.can_accept x0 x1) (Px.wireguard.ReplayWindow.can_accept y0 x1) (Ok .none .none H) := by
  unfold _root_.wireguard.ReplayWindow.can_accept Px.wireguard.ReplayWindow.can_accept; prefine
theorem _root_.Px.wireguard.ReplayWindow.accept.ref {H : Heap} {F0 : Locs} {x0 : _root_.wireguard.ReplayWindow} {y0 : _} {x1 : Aeneas.Std.U64} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.wireguard.ReplayWindow.accept x0 x1) (Px.wireguard.ReplayWindow.accept y0 x1) (Ok F0 F0 H) := by
  unfold _root_.wireguard.ReplayWindow.accept Px.wireguard.ReplayWindow.accept; prefine
theorem _root_.Px.wireguard.Tai64n.new.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U32}   :
    Refines Γ H (_root_.wireguard.Tai64n.new x0 x1) (Px.wireguard.Tai64n.new x0 x1) (Ok .none .none H) := by
  unfold _root_.wireguard.Tai64n.new Px.wireguard.Tai64n.new; prefine
theorem _root_.Px.wireguard.Tai64n.newer_than.ref {H : Heap} {x0 : _root_.wireguard.Tai64n} {x1 : _root_.wireguard.Tai64n}   :
    Refines Γ H (_root_.wireguard.Tai64n.newer_than x0 x1) (Px.wireguard.Tai64n.newer_than x0 x1) (Ok .none .none H) := by
  unfold _root_.wireguard.Tai64n.newer_than Px.wireguard.Tai64n.newer_than; prefine
end Ref
