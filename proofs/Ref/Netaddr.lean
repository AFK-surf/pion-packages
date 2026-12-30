import Reps.Netaddr
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.netaddr.SocketAddr.ip.ref {H : Heap} {x0 : _root_.netaddr.SocketAddr}   :
    Refines Γ H (_root_.netaddr.SocketAddr.ip x0) (Px.netaddr.SocketAddr.ip x0) (Ok .none .none H) := by
  unfold _root_.netaddr.SocketAddr.ip Px.netaddr.SocketAddr.ip; prefine
theorem _root_.Px.netaddr.IpAddr.eq.ref {H : Heap} {x0 : _root_.netaddr.IpAddr} {x1 : _root_.netaddr.IpAddr}   :
    Refines Γ H (_root_.netaddr.IpAddr.eq x0 x1) (Px.netaddr.IpAddr.eq x0 x1) (Ok .none .none H) := by
  unfold _root_.netaddr.IpAddr.eq Px.netaddr.IpAddr.eq; prefine
theorem _root_.Px.netaddr.SocketAddr.port.ref {H : Heap} {x0 : _root_.netaddr.SocketAddr}   :
    Refines Γ H (_root_.netaddr.SocketAddr.port x0) (Px.netaddr.SocketAddr.port x0) (Ok .none .none H) := by
  unfold _root_.netaddr.SocketAddr.port Px.netaddr.SocketAddr.port; prefine
theorem _root_.Px.netaddr.SocketAddr.new.ref {H : Heap} {x0 : _root_.netaddr.IpAddr} {x1 : Aeneas.Std.U32}   :
    Refines Γ H (_root_.netaddr.SocketAddr.new x0 x1) (Px.netaddr.SocketAddr.new x0 x1) (Ok .none .none H) := by
  unfold _root_.netaddr.SocketAddr.new Px.netaddr.SocketAddr.new; prefine
theorem _root_.Px.netaddr.IpAddr.bit_width.ref {H : Heap} {x0 : _root_.netaddr.IpAddr}   :
    Refines Γ H (_root_.netaddr.IpAddr.bit_width x0) (Px.netaddr.IpAddr.bit_width x0) (Ok .none .none H) := by
  unfold _root_.netaddr.IpAddr.bit_width Px.netaddr.IpAddr.bit_width; prefine
theorem _root_.Px.netaddr.mask64.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.netaddr.mask64 x0) (Px.netaddr.mask64 x0) (Ok .none .none H) := by
  unfold _root_.netaddr.mask64 Px.netaddr.mask64; prefine
theorem _root_.Px.netaddr.IpAddr.masked.ref {H : Heap} {x0 : _root_.netaddr.IpAddr} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.netaddr.IpAddr.masked x0 x1) (Px.netaddr.IpAddr.masked x0 x1) (Ok .none .none H) := by
  unfold _root_.netaddr.IpAddr.masked Px.netaddr.IpAddr.masked; prefine
theorem _root_.Px.netaddr.IpPrefix.new.ref {H : Heap} {x0 : _root_.netaddr.IpAddr} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.netaddr.IpPrefix.new x0 x1) (Px.netaddr.IpPrefix.new x0 x1) (Ok .none .none H) := by
  unfold _root_.netaddr.IpPrefix.new Px.netaddr.IpPrefix.new; prefine
theorem _root_.Px.netaddr.IpPrefix.contains.ref {H : Heap} {x0 : _root_.netaddr.IpPrefix} {x1 : _root_.netaddr.IpAddr}   :
    Refines Γ H (_root_.netaddr.IpPrefix.contains x0 x1) (Px.netaddr.IpPrefix.contains x0 x1) (Ok .none .none H) := by
  unfold _root_.netaddr.IpPrefix.contains Px.netaddr.IpPrefix.contains; prefine
end Ref
