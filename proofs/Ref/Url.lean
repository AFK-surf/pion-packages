import Reps.Url
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.url.puny_threshold.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.url.puny_threshold x0 x1) (Px.url.puny_threshold x0 x1) (Ok .none .none H) := by
  unfold _root_.url.puny_threshold Px.url.puny_threshold; prefine
theorem _root_.Px.url.puny_encode_digit.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.url.puny_encode_digit x0) (Px.url.puny_encode_digit x0) (Ok .none .none H) := by
  unfold _root_.url.puny_encode_digit Px.url.puny_encode_digit; prefine
theorem _root_.Px.url.puny_decode_digit.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.url.puny_decode_digit x0) (Px.url.puny_decode_digit x0) (Ok .none .none H) := by
  unfold _root_.url.puny_decode_digit Px.url.puny_decode_digit; prefine
theorem _root_.Px.url.encode_byte_mask.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.url.encode_byte_mask x0) (Px.url.encode_byte_mask x0) (Ok .none .none H) := by
  unfold _root_.url.encode_byte_mask Px.url.encode_byte_mask; prefine
theorem _root_.Px.url.Ipv4Addr.new.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.url.Ipv4Addr.new x0 x1 x2 x3) (Px.url.Ipv4Addr.new x0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.url.Ipv4Addr.new Px.url.Ipv4Addr.new; prefine
theorem _root_.Px.url.Ipv4Addr.octets.ref {H : Heap} {x0 : _root_.url.Ipv4Addr}   :
    Refines Γ H (_root_.url.Ipv4Addr.octets x0) (Px.url.Ipv4Addr.octets x0) (Ok .none .none H) := by
  unfold _root_.url.Ipv4Addr.octets Px.url.Ipv4Addr.octets; prefine
theorem _root_.Px.url.Ipv6Addr.new.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32} {x4 : Aeneas.Std.I32} {x5 : Aeneas.Std.I32} {x6 : Aeneas.Std.I32} {x7 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.url.Ipv6Addr.new x0 x1 x2 x3 x4 x5 x6 x7) (Px.url.Ipv6Addr.new x0 x1 x2 x3 x4 x5 x6 x7) (Ok .none .none H) := by
  unfold _root_.url.Ipv6Addr.new Px.url.Ipv6Addr.new; prefine
end Ref
