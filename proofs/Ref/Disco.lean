import Reps.Disco
import Ref.Netaddr
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.disco.socket_addr_eq.ref {H : Heap} {x0 : _root_.netaddr.SocketAddr} {x1 : _root_.netaddr.SocketAddr}   :
    Refines Γ H (_root_.disco.socket_addr_eq x0 x1) (Px.disco.socket_addr_eq x0 x1) (Ok .none .none H) := by
  unfold _root_.disco.socket_addr_eq Px.disco.socket_addr_eq; prefine
theorem _root_.Px.disco.find_endpoint.ref {H : Heap} {F0 : Locs} {x0 : (Pion.Array _root_.disco.EpState)} {y0 : _} {x1 : _root_.netaddr.SocketAddr} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.find_endpoint x0 x1) (Px.disco.find_endpoint y0 x1) (Ok .none .none H) := by
  unfold _root_.disco.find_endpoint Px.disco.find_endpoint; prefine
theorem _root_.Px.disco.max_endpoints.ref {H : Heap}    :
    Refines Γ H (_root_.disco.max_endpoints) (Px.disco.max_endpoints) (Ok .none .none H) := by
  unfold _root_.disco.max_endpoints Px.disco.max_endpoints; prefine
theorem _root_.Px.disco.PeerPathCore.upsert.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} {x1 : _root_.netaddr.SocketAddr} {x2 : Bool} {x3 : Bool} {x4 : Aeneas.Std.I64} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.PeerPathCore.upsert x0 x1 x2 x3 x4) (Px.disco.PeerPathCore.upsert y0 x1 x2 x3 x4) (Ok F0 F0 H) := by
  unfold _root_.disco.PeerPathCore.upsert Px.disco.PeerPathCore.upsert; prefine
theorem _root_.Px.disco.contains_addr.ref {H : Heap} {F0 : Locs} {x0 : (Pion.Array _root_.netaddr.SocketAddr)} {y0 : _} {x1 : _root_.netaddr.SocketAddr} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.contains_addr x0 x1) (Px.disco.contains_addr y0 x1) (Ok .none .none H) := by
  unfold _root_.disco.contains_addr Px.disco.contains_addr; prefine
theorem _root_.Px.disco.PeerPathCore.should_delete.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} {x1 : _root_.disco.EpState} {x2 : Aeneas.Std.I64} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.PeerPathCore.should_delete x0 x1 x2) (Px.disco.PeerPathCore.should_delete y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.disco.PeerPathCore.should_delete Px.disco.PeerPathCore.should_delete; prefine
theorem _root_.Px.disco.PeerPathCore.prune.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} {x1 : Aeneas.Std.I64} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.PeerPathCore.prune x0 x1) (Px.disco.PeerPathCore.prune y0 x1) (Ok F0 F0 H) := by
  unfold _root_.disco.PeerPathCore.prune Px.disco.PeerPathCore.prune; prefine
theorem _root_.Px.disco.PeerPathCore.on_netmap.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} {x1 : Aeneas.Std.I64} {F2 : Locs} {x2 : (Pion.Array _root_.netaddr.SocketAddr)} {y2 : _} (h0 : H.rep F0 x0 y0) (h2 : H.rep F2 x2 y2) (d0_2 : F0.Disj F2) :
    Refines Γ H (_root_.disco.PeerPathCore.on_netmap x0 x1 x2) (Px.disco.PeerPathCore.on_netmap y0 x1 y2) (Ok F0 F0 H) := by
  unfold _root_.disco.PeerPathCore.on_netmap Px.disco.PeerPathCore.on_netmap; prefine
theorem _root_.Px.disco.is6.ref {H : Heap} {x0 : _root_.netaddr.IpAddr}   :
    Refines Γ H (_root_.disco.is6 x0) (Px.disco.is6 x0) (Ok .none .none H) := by
  unfold _root_.disco.is6 Px.disco.is6; prefine
theorem _root_.Px.disco.ipv4_bits.ref {H : Heap} {x0 : _root_.netaddr.IpAddr}   :
    Refines Γ H (_root_.disco.ipv4_bits x0) (Px.disco.ipv4_bits x0) (Ok .none .none H) := by
  unfold _root_.disco.ipv4_bits Px.disco.ipv4_bits; prefine
theorem _root_.Px.disco.is_link_local_unicast.ref {H : Heap} {x0 : _root_.netaddr.IpAddr}   :
    Refines Γ H (_root_.disco.is_link_local_unicast x0) (Px.disco.is_link_local_unicast x0) (Ok .none .none H) := by
  unfold _root_.disco.is_link_local_unicast Px.disco.is_link_local_unicast; prefine
theorem _root_.Px.disco.is_link_local_v6.ref {H : Heap} {x0 : _root_.netaddr.SocketAddr}   :
    Refines Γ H (_root_.disco.is_link_local_v6 x0) (Px.disco.is_link_local_v6 x0) (Ok .none .none H) := by
  unfold _root_.disco.is_link_local_v6 Px.disco.is_link_local_v6; prefine
theorem _root_.Px.disco.tx_from_bytes.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.tx_from_bytes x0) (Px.disco.tx_from_bytes y0) (Ok .none .none H) := by
  unfold _root_.disco.tx_from_bytes Px.disco.tx_from_bytes; prefine
theorem _root_.Px.disco.tx_to_bytes.ref {H : Heap} {x0 : _root_.disco.TxId}   :
    Refines Γ H (_root_.disco.tx_to_bytes x0) (Px.disco.tx_to_bytes x0) (Ok .none .none H) := by
  unfold _root_.disco.tx_to_bytes Px.disco.tx_to_bytes; prefine
theorem _root_.Px.disco.PeerPathCore.on_rx_ping.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} {x1 : Aeneas.Std.I64} {x2 : _root_.disco.RxVia} {x3 : _root_.netaddr.SocketAddr} {F4 : Locs} {x4 : Pion.Bytes} {y4 : _} {F5 : Locs} {x5 : (Pion.Array _root_.disco.PathAction)} {y5 : _} (h0 : H.rep F0 x0 y0) (h4 : H.rep F4 x4 y4) (h5 : H.rep F5 x5 y5) (d0_4 : F0.Disj F4) (d0_5 : F0.Disj F5) (d5_4 : F5.Disj F4) :
    Refines Γ H (_root_.disco.PeerPathCore.on_rx_ping x0 x1 x2 x3 x4 x5) (Px.disco.PeerPathCore.on_rx_ping y0 x1 x2 x3 y4 y5) (Ok (F0.or F5) (F0.or F5) H) := by
  unfold _root_.disco.PeerPathCore.on_rx_ping Px.disco.PeerPathCore.on_rx_ping; prefine
theorem _root_.Px.disco.is_loopback.ref {H : Heap} {x0 : _root_.netaddr.IpAddr}   :
    Refines Γ H (_root_.disco.is_loopback x0) (Px.disco.is_loopback x0) (Ok .none .none H) := by
  unfold _root_.disco.is_loopback Px.disco.is_loopback; prefine
theorem _root_.Px.disco.is_private.ref {H : Heap} {x0 : _root_.netaddr.IpAddr}   :
    Refines Γ H (_root_.disco.is_private x0) (Px.disco.is_private x0) (Ok .none .none H) := by
  unfold _root_.disco.is_private Px.disco.is_private; prefine
theorem _root_.Px.disco.class_points.ref {H : Heap} {x0 : _root_.netaddr.IpAddr}   :
    Refines Γ H (_root_.disco.class_points x0) (Px.disco.class_points x0) (Ok .none .none H) := by
  unfold _root_.disco.class_points Px.disco.class_points; prefine
theorem _root_.Px.disco.better_addr.ref {H : Heap} {x0 : _root_.disco.AddrQuality} {x1 : _root_.disco.AddrQuality}   :
    Refines Γ H (_root_.disco.better_addr x0 x1) (Px.disco.better_addr x0 x1) (Ok .none .none H) := by
  unfold _root_.disco.better_addr Px.disco.better_addr; prefine
theorem _root_.Px.disco.is_best.ref {H : Heap} {x0 : (Option _root_.netaddr.SocketAddr)} {x1 : _root_.netaddr.SocketAddr}   :
    Refines Γ H (_root_.disco.is_best x0 x1) (Px.disco.is_best x0 x1) (Ok .none .none H) := by
  unfold _root_.disco.is_best Px.disco.is_best; prefine
theorem _root_.Px.disco.PeerPathCore.promote.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} {x1 : Aeneas.Std.I64} {x2 : _root_.netaddr.SocketAddr} {x3 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.PeerPathCore.promote x0 x1 x2 x3) (Px.disco.PeerPathCore.promote y0 x1 x2 x3) (Ok F0 F0 H) := by
  unfold _root_.disco.PeerPathCore.promote Px.disco.PeerPathCore.promote; prefine
theorem _root_.Px.disco.tx_eq.ref {H : Heap} {x0 : _root_.disco.TxId} {x1 : _root_.disco.TxId}   :
    Refines Γ H (_root_.disco.tx_eq x0 x1) (Px.disco.tx_eq x0 x1) (Ok .none .none H) := by
  unfold _root_.disco.tx_eq Px.disco.tx_eq; prefine
theorem _root_.Px.disco.find_tx.ref {H : Heap} {F0 : Locs} {x0 : (Pion.Array _root_.disco.SentPing)} {y0 : _} {x1 : _root_.disco.TxId} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.find_tx x0 x1) (Px.disco.find_tx y0 x1) (Ok .none .none H) := by
  unfold _root_.disco.find_tx Px.disco.find_tx; prefine
theorem _root_.Px.disco.PeerPathCore.on_rx_pong.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} {x1 : Aeneas.Std.I64} {x2 : _root_.disco.RxVia} {x3 : (Option _root_.netaddr.SocketAddr)} {F4 : Locs} {x4 : Pion.Bytes} {y4 : _} (h0 : H.rep F0 x0 y0) (h4 : H.rep F4 x4 y4) (d0_4 : F0.Disj F4) :
    Refines Γ H (_root_.disco.PeerPathCore.on_rx_pong x0 x1 x2 x3 x4) (Px.disco.PeerPathCore.on_rx_pong y0 x1 x2 x3 y4) (Ok F0 F0 H) := by
  unfold _root_.disco.PeerPathCore.on_rx_pong Px.disco.PeerPathCore.on_rx_pong; prefine
theorem _root_.Px.disco.PeerPathCore.has_pending_cmm.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.PeerPathCore.has_pending_cmm x0) (Px.disco.PeerPathCore.has_pending_cmm y0) (Ok .none .none H) := by
  unfold _root_.disco.PeerPathCore.has_pending_cmm Px.disco.PeerPathCore.has_pending_cmm; prefine
theorem _root_.Px.disco.max_in_flight.ref {H : Heap}    :
    Refines Γ H (_root_.disco.max_in_flight) (Px.disco.max_in_flight) (Ok .none .none H) := by
  unfold _root_.disco.max_in_flight Px.disco.max_in_flight; prefine
theorem _root_.Px.disco.PeerPathCore.ping_endpoint.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} {x1 : Aeneas.Std.I64} {x2 : Aeneas.Std.I32} {F3 : Locs} {x3 : (Pion.Array _root_.disco.PathAction)} {y3 : _} (h0 : H.rep F0 x0 y0) (h3 : H.rep F3 x3 y3) (d0_3 : F0.Disj F3) :
    Refines Γ H (_root_.disco.PeerPathCore.ping_endpoint x0 x1 x2 x3) (Px.disco.PeerPathCore.ping_endpoint y0 x1 x2 y3) (Ok (F0.or F3) (F0.or F3) H) := by
  unfold _root_.disco.PeerPathCore.ping_endpoint Px.disco.PeerPathCore.ping_endpoint; prefine
theorem _root_.Px.disco.PeerPathCore.probe_pending_cmm.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} {x1 : Aeneas.Std.I64} {F2 : Locs} {x2 : (Pion.Array _root_.disco.PathAction)} {y2 : _} (h0 : H.rep F0 x0 y0) (h2 : H.rep F2 x2 y2) (d0_2 : F0.Disj F2) :
    Refines Γ H (_root_.disco.PeerPathCore.probe_pending_cmm x0 x1 x2) (Px.disco.PeerPathCore.probe_pending_cmm y0 x1 y2) (Ok (F0.or F2) (F0.or F2) H) := by
  unfold _root_.disco.PeerPathCore.probe_pending_cmm Px.disco.PeerPathCore.probe_pending_cmm; prefine
theorem _root_.Px.disco.PeerPathCore.cmm_window_open.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} {x1 : Aeneas.Std.I64} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.PeerPathCore.cmm_window_open x0 x1) (Px.disco.PeerPathCore.cmm_window_open y0 x1) (Ok .none .none H) := by
  unfold _root_.disco.PeerPathCore.cmm_window_open Px.disco.PeerPathCore.cmm_window_open; prefine
theorem _root_.Px.disco.PeerPathCore.probe_round.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} {x1 : Aeneas.Std.I64} {F2 : Locs} {x2 : (Pion.Array _root_.disco.PathAction)} {y2 : _} (h0 : H.rep F0 x0 y0) (h2 : H.rep F2 x2 y2) (d0_2 : F0.Disj F2) :
    Refines Γ H (_root_.disco.PeerPathCore.probe_round x0 x1 x2) (Px.disco.PeerPathCore.probe_round y0 x1 y2) (Ok (F0.or F2) (F0.or F2) H) := by
  unfold _root_.disco.PeerPathCore.probe_round Px.disco.PeerPathCore.probe_round; prefine
theorem _root_.Px.disco.PeerPathCore.on_call_me_maybe.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} {x1 : Aeneas.Std.I64} {x2 : Bool} {F3 : Locs} {x3 : (Pion.Array _root_.netaddr.SocketAddr)} {y3 : _} {F4 : Locs} {x4 : (Pion.Array _root_.disco.PathAction)} {y4 : _} (h0 : H.rep F0 x0 y0) (h3 : H.rep F3 x3 y3) (h4 : H.rep F4 x4 y4) (d0_3 : F0.Disj F3) (d0_4 : F0.Disj F4) (d4_3 : F4.Disj F3) :
    Refines Γ H (_root_.disco.PeerPathCore.on_call_me_maybe x0 x1 x2 x3 x4) (Px.disco.PeerPathCore.on_call_me_maybe y0 x1 x2 y3 y4) (Ok (F0.or F4) (F0.or F4) H) := by
  unfold _root_.disco.PeerPathCore.on_call_me_maybe Px.disco.PeerPathCore.on_call_me_maybe; prefine
theorem _root_.Px.disco.PeerPathCore.on_network_generation.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} {x1 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.PeerPathCore.on_network_generation x0 x1) (Px.disco.PeerPathCore.on_network_generation y0 x1) (Ok F0 F0 H) := by
  unfold _root_.disco.PeerPathCore.on_network_generation Px.disco.PeerPathCore.on_network_generation; prefine
theorem _root_.Px.disco.PeerPathCore.session_active.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} {x1 : Aeneas.Std.I64} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.PeerPathCore.session_active x0 x1) (Px.disco.PeerPathCore.session_active y0 x1) (Ok .none .none H) := by
  unfold _root_.disco.PeerPathCore.session_active Px.disco.PeerPathCore.session_active; prefine
theorem _root_.Px.disco.PeerPathCore.ping_addr.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} {x1 : Aeneas.Std.I64} {x2 : _root_.netaddr.SocketAddr} {F3 : Locs} {x3 : (Pion.Array _root_.disco.PathAction)} {y3 : _} (h0 : H.rep F0 x0 y0) (h3 : H.rep F3 x3 y3) (d0_3 : F0.Disj F3) :
    Refines Γ H (_root_.disco.PeerPathCore.ping_addr x0 x1 x2 x3) (Px.disco.PeerPathCore.ping_addr y0 x1 x2 y3) (Ok (F0.or F3) (F0.or F3) H) := by
  unfold _root_.disco.PeerPathCore.ping_addr Px.disco.PeerPathCore.ping_addr; prefine
theorem _root_.Px.disco.PeerPathCore.want_full_ping.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} {x1 : Aeneas.Std.I64} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.PeerPathCore.want_full_ping x0 x1) (Px.disco.PeerPathCore.want_full_ping y0 x1) (Ok .none .none H) := by
  unfold _root_.disco.PeerPathCore.want_full_ping Px.disco.PeerPathCore.want_full_ping; prefine
theorem _root_.Px.disco.PeerPathCore.full_ping.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} {x1 : Aeneas.Std.I64} {x2 : Bool} {F3 : Locs} {x3 : (Pion.Array _root_.disco.PathAction)} {y3 : _} (h0 : H.rep F0 x0 y0) (h3 : H.rep F3 x3 y3) (d0_3 : F0.Disj F3) :
    Refines Γ H (_root_.disco.PeerPathCore.full_ping x0 x1 x2 x3) (Px.disco.PeerPathCore.full_ping y0 x1 x2 y3) (Ok (F0.or F3) (F0.or F3) H) := by
  unfold _root_.disco.PeerPathCore.full_ping Px.disco.PeerPathCore.full_ping; prefine
theorem _root_.Px.disco.PeerPathCore.on_tick.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} {x1 : Aeneas.Std.I64} {F2 : Locs} {x2 : (Pion.Array _root_.disco.PathAction)} {y2 : _} (h0 : H.rep F0 x0 y0) (h2 : H.rep F2 x2 y2) (d0_2 : F0.Disj F2) :
    Refines Γ H (_root_.disco.PeerPathCore.on_tick x0 x1 x2) (Px.disco.PeerPathCore.on_tick y0 x1 y2) (Ok (F0.or F2) (F0.or F2) H) := by
  unfold _root_.disco.PeerPathCore.on_tick Px.disco.PeerPathCore.on_tick; prefine
theorem _root_.Px.disco.queue_has.ref {H : Heap} {F0 : Locs} {x0 : (Pion.Array _root_.disco.TxId)} {y0 : _} {x1 : _root_.disco.TxId} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.queue_has x0 x1) (Px.disco.queue_has y0 x1) (Ok .none .none H) := by
  unfold _root_.disco.queue_has Px.disco.queue_has; prefine
theorem _root_.Px.disco.PeerPathCore.add_tx_ids.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} {F1 : Locs} {x1 : (Pion.Array Pion.Bytes)} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (d0_1 : F0.Disj F1) :
    Refines Γ H (_root_.disco.PeerPathCore.add_tx_ids x0 x1) (Px.disco.PeerPathCore.add_tx_ids y0 y1) (Ok F0 F0 H) := by
  unfold _root_.disco.PeerPathCore.add_tx_ids Px.disco.PeerPathCore.add_tx_ids; prefine
theorem _root_.Px.disco.PeerPathCore.expire.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} {x1 : Aeneas.Std.I64} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.PeerPathCore.expire x0 x1) (Px.disco.PeerPathCore.expire y0 x1) (Ok F0 F0 H) := by
  unfold _root_.disco.PeerPathCore.expire Px.disco.PeerPathCore.expire; prefine
theorem _root_.Px.disco.PeerPathCore.status.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.PeerPathCore.status x0) (Px.disco.PeerPathCore.status y0) (Ok .none .none H) := by
  unfold _root_.disco.PeerPathCore.status Px.disco.PeerPathCore.status; prefine
theorem _root_.Px.disco.kind_code.ref {H : Heap} {x0 : _root_.disco.PathKind}   :
    Refines Γ H (_root_.disco.kind_code x0) (Px.disco.kind_code x0) (Ok .none .none H) := by
  unfold _root_.disco.kind_code Px.disco.kind_code; prefine
theorem _root_.Px.disco.opt_addr_eq.ref {H : Heap} {x0 : (Option _root_.netaddr.SocketAddr)} {x1 : (Option _root_.netaddr.SocketAddr)}   :
    Refines Γ H (_root_.disco.opt_addr_eq x0 x1) (Px.disco.opt_addr_eq x0 x1) (Ok .none .none H) := by
  unfold _root_.disco.opt_addr_eq Px.disco.opt_addr_eq; prefine
theorem _root_.Px.disco.same_route.ref {H : Heap} {x0 : _root_.disco.PeerPathStatus} {x1 : _root_.disco.PeerPathStatus}   :
    Refines Γ H (_root_.disco.same_route x0 x1) (Px.disco.same_route x0 x1) (Ok .none .none H) := by
  unfold _root_.disco.same_route Px.disco.same_route; prefine
theorem _root_.Px.disco.PeerPathCore.step.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} {x1 : Aeneas.Std.I64} {F2 : Locs} {x2 : _root_.disco.PathEvent} {y2 : _} {F3 : Locs} {x3 : (Pion.Array Pion.Bytes)} {y3 : _} (h0 : H.rep F0 x0 y0) (h2 : H.rep F2 x2 y2) (h3 : H.rep F3 x3 y3) (d0_2 : F0.Disj F2) (d0_3 : F0.Disj F3) :
    Refines Γ H (_root_.disco.PeerPathCore.step x0 x1 x2 x3) (Px.disco.PeerPathCore.step y0 x1 y2 y3) (Ok F0 F0 H) := by
  unfold _root_.disco.PeerPathCore.step Px.disco.PeerPathCore.step; prefine
theorem _root_.Px.disco.max_actions_per_step.ref {H : Heap}    :
    Refines Γ H (_root_.disco.max_actions_per_step) (Px.disco.max_actions_per_step) (Ok .none .none H) := by
  unfold _root_.disco.max_actions_per_step Px.disco.max_actions_per_step; prefine
theorem _root_.Px.disco.Timings.tailscale_default.ref {H : Heap}    :
    Refines Γ H (_root_.disco.Timings.tailscale_default) (Px.disco.Timings.tailscale_default) (Ok .none .none H) := by
  unfold _root_.disco.Timings.tailscale_default Px.disco.Timings.tailscale_default; prefine
theorem _root_.Px.disco.no_path_status.ref {H : Heap}    :
    Refines Γ H (_root_.disco.no_path_status) (Px.disco.no_path_status) (Ok .none .none H) := by
  unfold _root_.disco.no_path_status Px.disco.no_path_status; prefine
theorem _root_.Px.disco.PeerPathCore.new.ref {H : Heap} {x0 : _root_.disco.Timings}   :
    Refines Γ H (_root_.disco.PeerPathCore.new x0) (Px.disco.PeerPathCore.new x0) (Ok .none .none H) := by
  unfold _root_.disco.PeerPathCore.new Px.disco.PeerPathCore.new; prefine
theorem _root_.Px.disco.PeerPathStatus.eq.ref {H : Heap} {x0 : _root_.disco.PeerPathStatus} {x1 : _root_.disco.PeerPathStatus}   :
    Refines Γ H (_root_.disco.PeerPathStatus.eq x0 x1) (Px.disco.PeerPathStatus.eq x0 x1) (Ok .none .none H) := by
  unfold _root_.disco.PeerPathStatus.eq Px.disco.PeerPathStatus.eq; prefine
theorem _root_.Px.disco.PeerPathCore.in_flight_count.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.PeerPathCore.in_flight_count x0) (Px.disco.PeerPathCore.in_flight_count y0) (Ok .none .none H) := by
  unfold _root_.disco.PeerPathCore.in_flight_count Px.disco.PeerPathCore.in_flight_count; prefine
theorem _root_.Px.disco.PeerPathCore.queued_tx_count.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.PeerPathCore} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.PeerPathCore.queued_tx_count x0) (Px.disco.PeerPathCore.queued_tx_count y0) (Ok .none .none H) := by
  unfold _root_.disco.PeerPathCore.queued_tx_count Px.disco.PeerPathCore.queued_tx_count; prefine
theorem _root_.Px.disco.magic_len.ref {H : Heap}    :
    Refines Γ H (_root_.disco.magic_len) (Px.disco.magic_len) (Ok .none .none H) := by
  unfold _root_.disco.magic_len Px.disco.magic_len; prefine
theorem _root_.Px.disco.header_len.ref {H : Heap}    :
    Refines Γ H (_root_.disco.header_len) (Px.disco.header_len) (Ok .none .none H) := by
  unfold _root_.disco.header_len Px.disco.header_len; prefine
theorem _root_.Px.disco.min_envelope_len.ref {H : Heap}    :
    Refines Γ H (_root_.disco.min_envelope_len) (Px.disco.min_envelope_len) (Ok .none .none H) := by
  unfold _root_.disco.min_envelope_len Px.disco.min_envelope_len; prefine
theorem _root_.Px.disco.max_padding.ref {H : Heap}    :
    Refines Γ H (_root_.disco.max_padding) (Px.disco.max_padding) (Ok .none .none H) := by
  unfold _root_.disco.max_padding Px.disco.max_padding; prefine
theorem _root_.Px.disco.magic_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.disco.magic_byte x0) (Px.disco.magic_byte x0) (Ok .none .none H) := by
  unfold _root_.disco.magic_byte Px.disco.magic_byte; prefine
theorem _root_.Px.disco.looks_like_disco.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.looks_like_disco x0) (Px.disco.looks_like_disco y0) (Ok .none .none H) := by
  unfold _root_.disco.looks_like_disco Px.disco.looks_like_disco; prefine
theorem _root_.Px.disco.copy_range.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.copy_range x0 x1 x2) (Px.disco.copy_range y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.disco.copy_range Px.disco.copy_range; prefine
theorem _root_.Px.disco.envelope_source.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.envelope_source x0) (Px.disco.envelope_source y0) (Ok .none .none H) := by
  unfold _root_.disco.envelope_source Px.disco.envelope_source; prefine
theorem _root_.Px.disco.all_zero.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.all_zero x0 x1 x2) (Px.disco.all_zero y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.disco.all_zero Px.disco.all_zero; prefine
theorem _root_.Px.disco.be64.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.be64 x0 x1) (Px.disco.be64 y0 x1) (Ok .none .none H) := by
  unfold _root_.disco.be64 Px.disco.be64; prefine
theorem _root_.Px.disco.put_be64.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.U64} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.put_be64 x0 x1 x2) (Px.disco.put_be64 y0 x1 x2) (Ok F0 F0 H) := by
  unfold _root_.disco.put_be64 Px.disco.put_be64; prefine
theorem _root_.Px.disco.read_addr_port.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.read_addr_port x0 x1) (Px.disco.read_addr_port y0 x1) (Ok .none .none H) := by
  unfold _root_.disco.read_addr_port Px.disco.read_addr_port; prefine
theorem _root_.Px.disco.write_addr_port.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : _root_.netaddr.SocketAddr} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.write_addr_port x0 x1 x2) (Px.disco.write_addr_port y0 x1 x2) (Ok F0 F0 H) := by
  unfold _root_.disco.write_addr_port Px.disco.write_addr_port; prefine
theorem _root_.Px.disco.parse_ping.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.parse_ping x0) (Px.disco.parse_ping y0) (Ok .none .none H) := by
  unfold _root_.disco.parse_ping Px.disco.parse_ping; prefine
theorem _root_.Px.disco.parse_pong.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.parse_pong x0) (Px.disco.parse_pong y0) (Ok .none .none H) := by
  unfold _root_.disco.parse_pong Px.disco.parse_pong; prefine
theorem _root_.Px.disco.parse_call_me_maybe.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.parse_call_me_maybe x0) (Px.disco.parse_call_me_maybe y0) (Ok .none .none H) := by
  unfold _root_.disco.parse_call_me_maybe Px.disco.parse_call_me_maybe; prefine
theorem _root_.Px.disco.parse_message.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.parse_message x0) (Px.disco.parse_message y0) (Ok .none .none H) := by
  unfold _root_.disco.parse_message Px.disco.parse_message; prefine
theorem _root_.Px.disco.clamp_padding.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.disco.clamp_padding x0) (Px.disco.clamp_padding x0) (Ok .none .none H) := by
  unfold _root_.disco.clamp_padding Px.disco.clamp_padding; prefine
theorem _root_.Px.disco.copy_into.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {F2 : Locs} {x2 : Pion.Bytes} {y2 : _} {x3 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0) (h2 : H.rep F2 x2 y2) (d0_2 : F0.Disj F2) :
    Refines Γ H (_root_.disco.copy_into x0 x1 x2 x3) (Px.disco.copy_into y0 x1 y2 x3) (Ok F0 F0 H) := by
  unfold _root_.disco.copy_into Px.disco.copy_into; prefine
theorem _root_.Px.disco.usable_node_key.ref {H : Heap} {F0 : Locs} {x0 : (Option Pion.Bytes)} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.usable_node_key x0) (Px.disco.usable_node_key y0) (Ok .none .none H) := by
  unfold _root_.disco.usable_node_key Px.disco.usable_node_key; prefine
theorem _root_.Px.disco.encode_message.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.Message} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.encode_message x0) (Px.disco.encode_message y0) (Ok .none .none H) := by
  unfold _root_.disco.encode_message Px.disco.encode_message; prefine
theorem _root_.Px.disco.Message.is_wire_valid.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.Message} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.disco.Message.is_wire_valid x0) (Px.disco.Message.is_wire_valid y0) (Ok .none .none H) := by
  unfold _root_.disco.Message.is_wire_valid Px.disco.Message.is_wire_valid; prefine
theorem _root_.Px.disco.opt_bytes_eq.ref {H : Heap} {F0 : Locs} {x0 : (Option Pion.Bytes)} {y0 : _} {F1 : Locs} {x1 : (Option Pion.Bytes)} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.disco.opt_bytes_eq x0 x1) (Px.disco.opt_bytes_eq y0 y1) (Ok .none .none H) := by
  unfold _root_.disco.opt_bytes_eq Px.disco.opt_bytes_eq; prefine
theorem _root_.Px.disco.Message.eq.ref {H : Heap} {F0 : Locs} {x0 : _root_.disco.Message} {y0 : _} {F1 : Locs} {x1 : _root_.disco.Message} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.disco.Message.eq x0 x1) (Px.disco.Message.eq y0 y1) (Ok .none .none H) := by
  unfold _root_.disco.Message.eq Px.disco.Message.eq; prefine
end Ref
