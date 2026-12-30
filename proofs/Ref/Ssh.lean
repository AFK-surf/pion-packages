import Reps.Ssh
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.ssh.cert_type_code.ref {H : Heap} {x0 : _root_.ssh.CertType}   :
    Refines Γ H (_root_.ssh.cert_type_code x0) (Px.ssh.cert_type_code x0) (Ok .none .none H) := by
  unfold _root_.ssh.cert_type_code Px.ssh.cert_type_code; prefine
theorem _root_.Px.ssh.cert_type_from_code.ref {H : Heap} {x0 : Aeneas.Std.U32}   :
    Refines Γ H (_root_.ssh.cert_type_from_code x0) (Px.ssh.cert_type_from_code x0) (Ok .none .none H) := by
  unfold _root_.ssh.cert_type_from_code Px.ssh.cert_type_from_code; prefine
theorem _root_.Px.ssh.cert_time_valid_code.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U64} {x2 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.ssh.cert_time_valid_code x0 x1 x2) (Px.ssh.cert_time_valid_code x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.ssh.cert_time_valid_code Px.ssh.cert_time_valid_code; prefine
theorem _root_.Px.ssh.cidr_rem_mask.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.ssh.cidr_rem_mask x0) (Px.ssh.cidr_rem_mask x0) (Ok .none .none H) := by
  unfold _root_.ssh.cidr_rem_mask Px.ssh.cidr_rem_mask; prefine
theorem _root_.Px.ssh.ssh_packet_padding_len.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.ssh.ssh_packet_padding_len x0 x1 x2) (Px.ssh.ssh_packet_padding_len x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.ssh.ssh_packet_padding_len Px.ssh.ssh_packet_padding_len; prefine
theorem _root_.Px.ssh.ssh_packet_header_err_code.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.U32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.ssh.ssh_packet_header_err_code x0 x1 x2 x3) (Px.ssh.ssh_packet_header_err_code x0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.ssh.ssh_packet_header_err_code Px.ssh.ssh_packet_header_err_code; prefine
end Ref
