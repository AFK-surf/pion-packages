import Reps.Mqtt
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.mqtt.qos_to_int.ref {H : Heap} {x0 : _root_.mqtt.QoS}   :
    Refines Γ H (_root_.mqtt.qos_to_int x0) (Px.mqtt.qos_to_int x0) (Ok .none .none H) := by
  unfold _root_.mqtt.qos_to_int Px.mqtt.qos_to_int; prefine
theorem _root_.Px.mqtt.qos_from_int_opt.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mqtt.qos_from_int_opt x0) (Px.mqtt.qos_from_int_opt x0) (Ok .none .none H) := by
  unfold _root_.mqtt.qos_from_int_opt Px.mqtt.qos_from_int_opt; prefine
theorem _root_.Px.mqtt.packet_type_from_int_opt.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mqtt.packet_type_from_int_opt x0) (Px.mqtt.packet_type_from_int_opt x0) (Ok .none .none H) := by
  unfold _root_.mqtt.packet_type_from_int_opt Px.mqtt.packet_type_from_int_opt; prefine
theorem _root_.Px.mqtt.vbi_encoded_len.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mqtt.vbi_encoded_len x0) (Px.mqtt.vbi_encoded_len x0) (Ok .none .none H) := by
  unfold _root_.mqtt.vbi_encoded_len Px.mqtt.vbi_encoded_len; prefine
theorem _root_.Px.mqtt.vbi_decode_2.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mqtt.vbi_decode_2 x0 x1) (Px.mqtt.vbi_decode_2 x0 x1) (Ok .none .none H) := by
  unfold _root_.mqtt.vbi_decode_2 Px.mqtt.vbi_decode_2; prefine
theorem _root_.Px.mqtt.vbi_decode_3.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mqtt.vbi_decode_3 x0 x1 x2) (Px.mqtt.vbi_decode_3 x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.mqtt.vbi_decode_3 Px.mqtt.vbi_decode_3; prefine
theorem _root_.Px.mqtt.vbi_decode_4.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mqtt.vbi_decode_4 x0 x1 x2 x3) (Px.mqtt.vbi_decode_4 x0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.mqtt.vbi_decode_4 Px.mqtt.vbi_decode_4; prefine
theorem _root_.Px.mqtt.fixed_header_flags_err_code.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mqtt.fixed_header_flags_err_code x0 x1) (Px.mqtt.fixed_header_flags_err_code x0 x1) (Ok .none .none H) := by
  unfold _root_.mqtt.fixed_header_flags_err_code Px.mqtt.fixed_header_flags_err_code; prefine
theorem _root_.Px.mqtt.is_utf8_cont_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.mqtt.is_utf8_cont_byte x0) (Px.mqtt.is_utf8_cont_byte x0) (Ok .none .none H) := by
  unfold _root_.mqtt.is_utf8_cont_byte Px.mqtt.is_utf8_cont_byte; prefine
end Ref
