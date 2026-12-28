import Reps.Quic
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.quic.varint_max.eq_pure : Px.quic.varint_max = pure _root_.quic.varint_max := by
  first | rfl | (unfold Px.quic.varint_max _root_.quic.varint_max; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.quic.varint_len.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.quic.varint_len x0) (Px.quic.varint_len x0) (Ok .none .none H) := by
  unfold _root_.quic.varint_len Px.quic.varint_len; prefine
theorem _root_.Px.quic.write_varint.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.U64} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.write_varint x0 x1 x2) (Px.quic.write_varint y0 x1 x2) (Ok F0 F0 H) := by
  unfold _root_.quic.write_varint Px.quic.write_varint; prefine
theorem _root_.Px.quic.read_varint.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.read_varint x0 x1 x2) (Px.quic.read_varint y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.quic.read_varint Px.quic.read_varint; prefine
theorem _root_.Px.quic.bbr_max_bw_bps.eq_pure : Px.quic.bbr_max_bw_bps = pure _root_.quic.bbr_max_bw_bps := by
  first | rfl | (unfold Px.quic.bbr_max_bw_bps _root_.quic.bbr_max_bw_bps; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.quic.bbr1_min_effective_rtt_us.eq_pure : Px.quic.bbr1_min_effective_rtt_us = pure _root_.quic.bbr1_min_effective_rtt_us := by
  first | rfl | (unfold Px.quic.bbr1_min_effective_rtt_us _root_.quic.bbr1_min_effective_rtt_us; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.quic.bbr_max_rtt_us.eq_pure : Px.quic.bbr_max_rtt_us = pure _root_.quic.bbr_max_rtt_us := by
  first | rfl | (unfold Px.quic.bbr_max_rtt_us _root_.quic.bbr_max_rtt_us; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.quic.bbr_max_window.eq_pure : Px.quic.bbr_max_window = pure _root_.quic.bbr_max_window := by
  first | rfl | (unfold Px.quic.bbr_max_window _root_.quic.bbr_max_window; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.quic.bbr_high_gain_num.eq_pure : Px.quic.bbr_high_gain_num = pure _root_.quic.bbr_high_gain_num := by
  first | rfl | (unfold Px.quic.bbr_high_gain_num _root_.quic.bbr_high_gain_num; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.quic.bbr_high_gain_den.eq_pure : Px.quic.bbr_high_gain_den = pure _root_.quic.bbr_high_gain_den := by
  first | rfl | (unfold Px.quic.bbr_high_gain_den _root_.quic.bbr_high_gain_den; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.quic.recovery_time_max.eq_pure : Px.quic.recovery_time_max = pure _root_.quic.recovery_time_max := by
  first | rfl | (unfold Px.quic.recovery_time_max _root_.quic.recovery_time_max; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.quic.packet_num_max.eq_pure : Px.quic.packet_num_max = pure _root_.quic.packet_num_max := by
  first | rfl | (unfold Px.quic.packet_num_max _root_.quic.packet_num_max; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.quic.cubic_span_ms.eq_pure : Px.quic.cubic_span_ms = pure _root_.quic.cubic_span_ms := by
  first | rfl | (unfold Px.quic.cubic_span_ms _root_.quic.cubic_span_ms; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.quic.cubic_max_window.eq_pure : Px.quic.cubic_max_window = pure _root_.quic.cubic_max_window := by
  first | rfl | (unfold Px.quic.cubic_max_window _root_.quic.cubic_max_window; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.quic.max_ack_ranges.eq_pure : Px.quic.max_ack_ranges = pure _root_.quic.max_ack_ranges := by
  first | rfl | (unfold Px.quic.max_ack_ranges _root_.quic.max_ack_ranges; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.quic.max_streams_limit.eq_pure : Px.quic.max_streams_limit = pure _root_.quic.max_streams_limit := by
  first | rfl | (unfold Px.quic.max_streams_limit _root_.quic.max_streams_limit; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.quic.quic_v1_version.eq_pure : Px.quic.quic_v1_version = pure _root_.quic.quic_v1_version := by
  first | rfl | (unfold Px.quic.quic_v1_version _root_.quic.quic_v1_version; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.quic.initial_rtt_us.eq_pure : Px.quic.initial_rtt_us = pure _root_.quic.initial_rtt_us := by
  first | rfl | (unfold Px.quic.initial_rtt_us _root_.quic.initial_rtt_us; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.quic.recovery_granularity_us.eq_pure : Px.quic.recovery_granularity_us = pure _root_.quic.recovery_granularity_us := by
  first | rfl | (unfold Px.quic.recovery_granularity_us _root_.quic.recovery_granularity_us; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.quic.grease_quic_bit_id.eq_pure : Px.quic.grease_quic_bit_id = pure _root_.quic.grease_quic_bit_id := by
  first | rfl | (unfold Px.quic.grease_quic_bit_id _root_.quic.grease_quic_bit_id; simp only [pionM_pure_bind]; rfl)
theorem _root_.Px.quic.max_i64.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.quic.max_i64 x0 x1) (Px.quic.max_i64 x0 x1) (Ok .none .none H) := by
  unfold _root_.quic.max_i64 Px.quic.max_i64; prefine
theorem _root_.Px.quic.min_i64.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.quic.min_i64 x0 x1) (Px.quic.min_i64 x0 x1) (Ok .none .none H) := by
  unfold _root_.quic.min_i64 Px.quic.min_i64; prefine
theorem _root_.Px.quic.bbr_bandwidth_bps.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.quic.bbr_bandwidth_bps x0 x1) (Px.quic.bbr_bandwidth_bps x0 x1) (Ok .none .none H) := by
  unfold _root_.quic.bbr_bandwidth_bps Px.quic.bbr_bandwidth_bps; prefine
theorem _root_.Px.quic.bbr_sample_valid.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64} {x2 : Aeneas.Std.I64} {x3 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.quic.bbr_sample_valid x0 x1 x2 x3) (Px.quic.bbr_sample_valid x0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.quic.bbr_sample_valid Px.quic.bbr_sample_valid; prefine
theorem _root_.Px.quic.bbr1_effective_rtt_us.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.quic.bbr1_effective_rtt_us x0) (Px.quic.bbr1_effective_rtt_us x0) (Ok .none .none H) := by
  unfold _root_.quic.bbr1_effective_rtt_us Px.quic.bbr1_effective_rtt_us; prefine
theorem _root_.Px.quic.bbr_bdp_bytes.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.quic.bbr_bdp_bytes x0 x1) (Px.quic.bbr_bdp_bytes x0 x1) (Ok .none .none H) := by
  unfold _root_.quic.bbr_bdp_bytes Px.quic.bbr_bdp_bytes; prefine
theorem _root_.Px.quic.bbr_inflight_bytes.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64} {x2 : Aeneas.Std.I64} {x3 : Aeneas.Std.I64} {x4 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.quic.bbr_inflight_bytes x0 x1 x2 x3 x4) (Px.quic.bbr_inflight_bytes x0 x1 x2 x3 x4) (Ok .none .none H) := by
  unfold _root_.quic.bbr_inflight_bytes Px.quic.bbr_inflight_bytes; prefine
theorem _root_.Px.quic.bbr_target_cwnd.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64} {x2 : Aeneas.Std.I64} {x3 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.quic.bbr_target_cwnd x0 x1 x2 x3) (Px.quic.bbr_target_cwnd x0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.quic.bbr_target_cwnd Px.quic.bbr_target_cwnd; prefine
theorem _root_.Px.quic.bbr_pacing_gain.ref {H : Heap} {x0 : _root_.quic.BbrMode} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.quic.bbr_pacing_gain x0 x1) (Px.quic.bbr_pacing_gain x0 x1) (Ok .none .none H) := by
  unfold _root_.quic.bbr_pacing_gain Px.quic.bbr_pacing_gain; prefine
theorem _root_.Px.quic.bbr_full_bw_grown.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.quic.bbr_full_bw_grown x0 x1) (Px.quic.bbr_full_bw_grown x0 x1) (Ok .none .none H) := by
  unfold _root_.quic.bbr_full_bw_grown Px.quic.bbr_full_bw_grown; prefine
theorem _root_.Px.quic.wipe_bytes.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.wipe_bytes x0) (Px.quic.wipe_bytes y0) (Ok F0 F0 H) := by
  unfold _root_.quic.wipe_bytes Px.quic.wipe_bytes; prefine
theorem _root_.Px.quic.copy_slice.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.copy_slice x0 x1 x2) (Px.quic.copy_slice y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.quic.copy_slice Px.quic.copy_slice; prefine
theorem _root_.Px.quic.build_nonce.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.U64} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.build_nonce x0 x1) (Px.quic.build_nonce y0 x1) (Ok .none .none H) := by
  unfold _root_.quic.build_nonce Px.quic.build_nonce; prefine
theorem _root_.Px.quic.reserved_bits_valid.ref {H : Heap} {x0 : Bool} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.quic.reserved_bits_valid x0 x1) (Px.quic.reserved_bits_valid x0 x1) (Ok .none .none H) := by
  unfold _root_.quic.reserved_bits_valid Px.quic.reserved_bits_valid; prefine
theorem _root_.Px.quic.apply_hp_mask.ref {H : Heap} {x0 : Bool} {x1 : Aeneas.Std.I32} {F2 : Locs} {x2 : Pion.Bytes} {y2 : _} {F3 : Locs} {x3 : Pion.Bytes} {y3 : _} {x4 : Aeneas.Std.I32} (h2 : H.rep F2 x2 y2) (h3 : H.rep F3 x3 y3) (d3_2 : F3.Disj F2) :
    Refines Γ H (_root_.quic.apply_hp_mask x0 x1 x2 x3 x4) (Px.quic.apply_hp_mask x0 x1 y2 y3 x4) (Ok F3 F3 H) := by
  unfold _root_.quic.apply_hp_mask Px.quic.apply_hp_mask; prefine
theorem _root_.Px.quic.remove_hp_mask.ref {H : Heap} {x0 : Bool} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} {F2 : Locs} {x2 : Pion.Bytes} {y2 : _} {x3 : Aeneas.Std.I32} (h1 : H.rep F1 x1 y1) (h2 : H.rep F2 x2 y2) (d2_1 : F2.Disj F1) :
    Refines Γ H (_root_.quic.remove_hp_mask x0 x1 x2 x3) (Px.quic.remove_hp_mask x0 y1 y2 x3) (Ok F2 F2 H) := by
  unfold _root_.quic.remove_hp_mask Px.quic.remove_hp_mask; prefine
theorem _root_.Px.quic.cube_root.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.quic.cube_root x0) (Px.quic.cube_root x0) (Ok .none .none H) := by
  unfold _root_.quic.cube_root Px.quic.cube_root; prefine
theorem _root_.Px.quic.cubic_k_ms.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64} {x2 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.quic.cubic_k_ms x0 x1 x2) (Px.quic.cubic_k_ms x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.quic.cubic_k_ms Px.quic.cubic_k_ms; prefine
theorem _root_.Px.quic.cubic_window.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64} {x2 : Aeneas.Std.I64} {x3 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.quic.cubic_window x0 x1 x2 x3) (Px.quic.cubic_window x0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.quic.cubic_window Px.quic.cubic_window; prefine
theorem _root_.Px.quic.cubic_reduced_window.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.quic.cubic_reduced_window x0 x1) (Px.quic.cubic_reduced_window x0 x1) (Ok .none .none H) := by
  unfold _root_.quic.cubic_reduced_window Px.quic.cubic_reduced_window; prefine
theorem _root_.Px.quic.cubic_plateau.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.quic.cubic_plateau x0 x1) (Px.quic.cubic_plateau x0 x1) (Ok .none .none H) := by
  unfold _root_.quic.cubic_plateau Px.quic.cubic_plateau; prefine
theorem _root_.Px.quic.frame_allowed_in_level.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : _root_.quic.PacketLevel}   :
    Refines Γ H (_root_.quic.frame_allowed_in_level x0 x1) (Px.quic.frame_allowed_in_level x0 x1) (Ok .none .none H) := by
  unfold _root_.quic.frame_allowed_in_level Px.quic.frame_allowed_in_level; prefine
theorem _root_.Px.quic.frame_type_code.ref {H : Heap} {F0 : Locs} {x0 : _root_.quic.Frame} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.frame_type_code x0) (Px.quic.frame_type_code y0) (Ok .none .none H) := by
  unfold _root_.quic.frame_type_code Px.quic.frame_type_code; prefine
theorem _root_.Px.quic.validate_ack.ref {H : Heap} {F0 : Locs} {x0 : _root_.quic.AckFrame} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.validate_ack x0) (Px.quic.validate_ack y0) (Ok .none .none H) := by
  unfold _root_.quic.validate_ack Px.quic.validate_ack; prefine
theorem _root_.Px.quic.checked_add_int.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.quic.checked_add_int x0 x1) (Px.quic.checked_add_int x0 x1) (Ok .none .none H) := by
  unfold _root_.quic.checked_add_int Px.quic.checked_add_int; prefine
theorem _root_.Px.quic.frame_encoded_len.ref {H : Heap} {F0 : Locs} {x0 : _root_.quic.Frame} {y0 : _} {x1 : Bool} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.frame_encoded_len x0 x1) (Px.quic.frame_encoded_len y0 x1) (Ok .none .none H) := by
  unfold _root_.quic.frame_encoded_len Px.quic.frame_encoded_len; prefine
theorem _root_.Px.quic.write_slice.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {F2 : Locs} {x2 : Pion.Bytes} {y2 : _} (h0 : H.rep F0 x0 y0) (h2 : H.rep F2 x2 y2) (d0_2 : F0.Disj F2) :
    Refines Γ H (_root_.quic.write_slice x0 x1 x2) (Px.quic.write_slice y0 x1 y2) (Ok F0 F0 H) := by
  unfold _root_.quic.write_slice Px.quic.write_slice; prefine
theorem _root_.Px.quic.write_frame.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {F2 : Locs} {x2 : _root_.quic.Frame} {y2 : _} {x3 : Bool} (h0 : H.rep F0 x0 y0) (h2 : H.rep F2 x2 y2) (d0_2 : F0.Disj F2) :
    Refines Γ H (_root_.quic.write_frame x0 x1 x2 x3) (Px.quic.write_frame y0 x1 y2 x3) (Ok F0 F0 H) := by
  unfold _root_.quic.write_frame Px.quic.write_frame; prefine
theorem _root_.Px.quic.encode_frame.ref {H : Heap} {F0 : Locs} {x0 : _root_.quic.Frame} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.encode_frame x0) (Px.quic.encode_frame y0) (Ok .none .none H) := by
  unfold _root_.quic.encode_frame Px.quic.encode_frame; prefine
theorem _root_.Px.quic.encode_frames.ref {H : Heap} {F0 : Locs} {x0 : (Pion.Array _root_.quic.Frame)} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.encode_frames x0) (Px.quic.encode_frames y0) (Ok .none .none H) := by
  unfold _root_.quic.encode_frames Px.quic.encode_frames; prefine
theorem _root_.Px.quic.decode_ack_frame.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Bool} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.decode_ack_frame x0 x1 x2 x3) (Px.quic.decode_ack_frame y0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.quic.decode_ack_frame Px.quic.decode_ack_frame; prefine
theorem _root_.Px.quic.u64_len_fits.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.quic.u64_len_fits x0 x1) (Px.quic.u64_len_fits x0 x1) (Ok .none .none H) := by
  unfold _root_.quic.u64_len_fits Px.quic.u64_len_fits; prefine
theorem _root_.Px.quic.decode_frame.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.decode_frame x0 x1 x2) (Px.quic.decode_frame y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.quic.decode_frame Px.quic.decode_frame; prefine
theorem _root_.Px.quic.decode_frames.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.decode_frames x0) (Px.quic.decode_frames y0) (Ok .none .none H) := by
  unfold _root_.quic.decode_frames Px.quic.decode_frames; prefine
theorem _root_.Px.quic.decode_frames_for_level.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : _root_.quic.PacketLevel} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.decode_frames_for_level x0 x1) (Px.quic.decode_frames_for_level y0 x1) (Ok .none .none H) := by
  unfold _root_.quic.decode_frames_for_level Px.quic.decode_frames_for_level; prefine
theorem _root_.Px.quic.validate_packet_fixed_bit.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Bool}   :
    Refines Γ H (_root_.quic.validate_packet_fixed_bit x0 x1) (Px.quic.validate_packet_fixed_bit x0 x1) (Ok .none .none H) := by
  unfold _root_.quic.validate_packet_fixed_bit Px.quic.validate_packet_fixed_bit; prefine
theorem _root_.Px.quic.read_u32_be.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.read_u32_be x0 x1) (Px.quic.read_u32_be y0 x1) (Ok .none .none H) := by
  unfold _root_.quic.read_u32_be Px.quic.read_u32_be; prefine
theorem _root_.Px.quic.parse_packet_header_with_grease.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32} {x4 : Bool} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.parse_packet_header_with_grease x0 x1 x2 x3 x4) (Px.quic.parse_packet_header_with_grease y0 x1 x2 x3 x4) (Ok .none .none H) := by
  unfold _root_.quic.parse_packet_header_with_grease Px.quic.parse_packet_header_with_grease; prefine
theorem _root_.Px.quic.parse_packet_header.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.parse_packet_header x0 x1 x2 x3) (Px.quic.parse_packet_header y0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.quic.parse_packet_header Px.quic.parse_packet_header; prefine
theorem _root_.Px.quic.next_coalesced_packet_with_grease.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Bool} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.next_coalesced_packet_with_grease x0 x1 x2 x3) (Px.quic.next_coalesced_packet_with_grease y0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.quic.next_coalesced_packet_with_grease Px.quic.next_coalesced_packet_with_grease; prefine
theorem _root_.Px.quic.next_coalesced_packet.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.next_coalesced_packet x0 x1 x2) (Px.quic.next_coalesced_packet y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.quic.next_coalesced_packet Px.quic.next_coalesced_packet; prefine
theorem _root_.Px.quic.packet_number_encoded_len.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : (Option Aeneas.Std.U64)}   :
    Refines Γ H (_root_.quic.packet_number_encoded_len x0 x1) (Px.quic.packet_number_encoded_len x0 x1) (Ok .none .none H) := by
  unfold _root_.quic.packet_number_encoded_len Px.quic.packet_number_encoded_len; prefine
theorem _root_.Px.quic.encode_packet_number.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : (Option Aeneas.Std.U64)}   :
    Refines Γ H (_root_.quic.encode_packet_number x0 x1) (Px.quic.encode_packet_number x0 x1) (Ok .none .none H) := by
  unfold _root_.quic.encode_packet_number Px.quic.encode_packet_number; prefine
theorem _root_.Px.quic.decode_packet_number.ref {H : Heap} {x0 : (Option Aeneas.Std.U64)} {x1 : Aeneas.Std.U64} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.quic.decode_packet_number x0 x1 x2) (Px.quic.decode_packet_number x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.quic.decode_packet_number Px.quic.decode_packet_number; prefine
theorem _root_.Px.quic.write_packet_number.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.U64} {x3 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.write_packet_number x0 x1 x2 x3) (Px.quic.write_packet_number y0 x1 x2 x3) (Ok F0 F0 H) := by
  unfold _root_.quic.write_packet_number Px.quic.write_packet_number; prefine
theorem _root_.Px.quic.read_packet_number.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} {x3 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.read_packet_number x0 x1 x2 x3) (Px.quic.read_packet_number y0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.quic.read_packet_number Px.quic.read_packet_number; prefine
theorem _root_.Px.quic.min_u64.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.quic.min_u64 x0 x1) (Px.quic.min_u64 x0 x1) (Ok .none .none H) := by
  unfold _root_.quic.min_u64 Px.quic.min_u64; prefine
theorem _root_.Px.quic.RttEstimate.initial.ref {H : Heap}    :
    Refines Γ H (_root_.quic.RttEstimate.initial) (Px.quic.RttEstimate.initial) (Ok .none .none H) := by
  unfold _root_.quic.RttEstimate.initial Px.quic.RttEstimate.initial; prefine
theorem _root_.Px.quic.RttEstimate.sample.ref {H : Heap} {x0 : _root_.quic.RttEstimate} {x1 : Aeneas.Std.I64} {x2 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.quic.RttEstimate.sample x0 x1 x2) (Px.quic.RttEstimate.sample x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.quic.RttEstimate.sample Px.quic.RttEstimate.sample; prefine
theorem _root_.Px.quic.RttEstimate.loss_delay_us.ref {H : Heap} {x0 : _root_.quic.RttEstimate}   :
    Refines Γ H (_root_.quic.RttEstimate.loss_delay_us x0) (Px.quic.RttEstimate.loss_delay_us x0) (Ok .none .none H) := by
  unfold _root_.quic.RttEstimate.loss_delay_us Px.quic.RttEstimate.loss_delay_us; prefine
theorem _root_.Px.quic.RttEstimate.pto_us.ref {H : Heap} {x0 : _root_.quic.RttEstimate} {x1 : Aeneas.Std.I64} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.quic.RttEstimate.pto_us x0 x1 x2) (Px.quic.RttEstimate.pto_us x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.quic.RttEstimate.pto_us Px.quic.RttEstimate.pto_us; prefine
theorem _root_.Px.quic.recovery_packet_lost.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U64} {x2 : Aeneas.Std.I64} {x3 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.quic.recovery_packet_lost x0 x1 x2 x3) (Px.quic.recovery_packet_lost x0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.quic.recovery_packet_lost Px.quic.recovery_packet_lost; prefine
theorem _root_.Px.quic.flow_credit.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U64} {x2 : Aeneas.Std.U64} {x3 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.quic.flow_credit x0 x1 x2 x3) (Px.quic.flow_credit x0 x1 x2 x3) (Ok .none .none H) := by
  unfold _root_.quic.flow_credit Px.quic.flow_credit; prefine
theorem _root_.Px.quic.initial_window.ref {H : Heap} {x0 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.quic.initial_window x0) (Px.quic.initial_window x0) (Ok .none .none H) := by
  unfold _root_.quic.initial_window Px.quic.initial_window; prefine
theorem _root_.Px.quic.window_limited.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64} {x2 : Aeneas.Std.I64} {x3 : Aeneas.Std.I64} {x4 : Bool}   :
    Refines Γ H (_root_.quic.window_limited x0 x1 x2 x3 x4) (Px.quic.window_limited x0 x1 x2 x3 x4) (Ok .none .none H) := by
  unfold _root_.quic.window_limited Px.quic.window_limited; prefine
theorem _root_.Px.quic.reno_reduced_window.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.quic.reno_reduced_window x0 x1) (Px.quic.reno_reduced_window x0 x1) (Ok .none .none H) := by
  unfold _root_.quic.reno_reduced_window Px.quic.reno_reduced_window; prefine
theorem _root_.Px.quic.reno_ack_window.ref {H : Heap} {x0 : Aeneas.Std.I64} {x1 : Aeneas.Std.I64} {x2 : Aeneas.Std.I64} {x3 : Aeneas.Std.I64} {x4 : Aeneas.Std.I64}  (hz : DivOk (Pion.I64.add x4 (Pion.I64.mul x2 x3)) x0) :
    Refines Γ H (_root_.quic.reno_ack_window x0 x1 x2 x3 x4) (Px.quic.reno_ack_window x0 x1 x2 x3 x4) (Ok .none .none H) := by
  unfold _root_.quic.reno_ack_window Px.quic.reno_ack_window; prefine
theorem _root_.Px.quic.TransportParams.default.ref {H : Heap}    :
    Refines Γ H (_root_.quic.TransportParams.default) (Px.quic.TransportParams.default) (Ok .none .none H) := by
  unfold _root_.quic.TransportParams.default Px.quic.TransportParams.default; prefine
theorem _root_.Px.quic.validate_cid_opt.ref {H : Heap} {F0 : Locs} {x0 : (Option Pion.Bytes)} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.validate_cid_opt x0) (Px.quic.validate_cid_opt y0) (Ok .none .none H) := by
  unfold _root_.quic.validate_cid_opt Px.quic.validate_cid_opt; prefine
theorem _root_.Px.quic.validate_preferred_addr.ref {H : Heap} {F0 : Locs} {x0 : _root_.quic.PreferredAddress} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.validate_preferred_addr x0) (Px.quic.validate_preferred_addr y0) (Ok .none .none H) := by
  unfold _root_.quic.validate_preferred_addr Px.quic.validate_preferred_addr; prefine
theorem _root_.Px.quic.tp_varint_size.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.quic.tp_varint_size x0 x1) (Px.quic.tp_varint_size x0 x1) (Ok .none .none H) := by
  unfold _root_.quic.tp_varint_size Px.quic.tp_varint_size; prefine
theorem _root_.Px.quic.tp_bytes_size.ref {H : Heap} {x0 : Aeneas.Std.U64} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.quic.tp_bytes_size x0 x1) (Px.quic.tp_bytes_size x0 y1) (Ok .none .none H) := by
  unfold _root_.quic.tp_bytes_size Px.quic.tp_bytes_size; prefine
theorem _root_.Px.quic.write_tp_varint.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.U64} {x3 : Aeneas.Std.U64} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.write_tp_varint x0 x1 x2 x3) (Px.quic.write_tp_varint y0 x1 x2 x3) (Ok F0 F0 H) := by
  unfold _root_.quic.write_tp_varint Px.quic.write_tp_varint; prefine
theorem _root_.Px.quic.write_tp_bytes.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.U64} {F3 : Locs} {x3 : Pion.Bytes} {y3 : _} (h0 : H.rep F0 x0 y0) (h3 : H.rep F3 x3 y3) (d0_3 : F0.Disj F3) :
    Refines Γ H (_root_.quic.write_tp_bytes x0 x1 x2 x3) (Px.quic.write_tp_bytes y0 x1 x2 y3) (Ok F0 (F0.or F3) H) := by
  unfold _root_.quic.write_tp_bytes Px.quic.write_tp_bytes; prefine
theorem _root_.Px.quic.write_u16_be.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.write_u16_be x0 x1 x2) (Px.quic.write_u16_be y0 x1 x2) (Ok F0 F0 H) := by
  unfold _root_.quic.write_u16_be Px.quic.write_u16_be; prefine
theorem _root_.Px.quic.read_exact_tp_varint.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.read_exact_tp_varint x0 x1 x2) (Px.quic.read_exact_tp_varint y0 x1 x2) (Ok .none .none H) := by
  unfold _root_.quic.read_exact_tp_varint Px.quic.read_exact_tp_varint; prefine
theorem _root_.Px.quic.decode_grease_quic_bit.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.I32} {x2 : Bool}   :
    Refines Γ H (_root_.quic.decode_grease_quic_bit x0 x1 x2) (Px.quic.decode_grease_quic_bit x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.quic.decode_grease_quic_bit Px.quic.decode_grease_quic_bit; prefine
theorem _root_.Px.quic.read_u16_be.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.read_u16_be x0 x1) (Px.quic.read_u16_be y0 x1) (Ok .none .none H) := by
  unfold _root_.quic.read_u16_be Px.quic.read_u16_be; prefine
theorem _root_.Px.quic.bytes_equal.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.quic.bytes_equal x0 x1) (Px.quic.bytes_equal y0 y1) (Ok .none .none H) := by
  unfold _root_.quic.bytes_equal Px.quic.bytes_equal; prefine
theorem _root_.Px.quic.validate_server_cid_params.ref {H : Heap} {F0 : Locs} {x0 : _root_.quic.TransportParams} {y0 : _} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} {F2 : Locs} {x2 : Pion.Bytes} {y2 : _} {F3 : Locs} {x3 : (Option Pion.Bytes)} {y3 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) (h2 : H.rep F2 x2 y2) (h3 : H.rep F3 x3 y3)  :
    Refines Γ H (_root_.quic.validate_server_cid_params x0 x1 x2 x3) (Px.quic.validate_server_cid_params y0 y1 y2 y3) (Ok .none .none H) := by
  unfold _root_.quic.validate_server_cid_params Px.quic.validate_server_cid_params; prefine
theorem _root_.Px.quic.validate_client_cid_params.ref {H : Heap} {F0 : Locs} {x0 : _root_.quic.TransportParams} {y0 : _} {F1 : Locs} {x1 : Pion.Bytes} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1)  :
    Refines Γ H (_root_.quic.validate_client_cid_params x0 x1) (Px.quic.validate_client_cid_params y0 y1) (Ok .none .none H) := by
  unfold _root_.quic.validate_client_cid_params Px.quic.validate_client_cid_params; prefine
theorem _root_.Px.quic.quic_error_eq.ref {H : Heap} {x0 : _root_.quic.QuicError} {x1 : _root_.quic.QuicError}   :
    Refines Γ H (_root_.quic.quic_error_eq x0 x1) (Px.quic.quic_error_eq x0 x1) (Ok .none .none H) := by
  unfold _root_.quic.quic_error_eq Px.quic.quic_error_eq; prefine
theorem _root_.Px.quic.encode_varint.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.quic.encode_varint x0) (Px.quic.encode_varint x0) (Ok .none .none H) := by
  unfold _root_.quic.encode_varint Px.quic.encode_varint; prefine
theorem _root_.Px.quic.decode_varint.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.decode_varint x0) (Px.quic.decode_varint y0) (Ok .none .none H) := by
  unfold _root_.quic.decode_varint Px.quic.decode_varint; prefine
theorem _root_.Px.quic.write_u32_be.ref {H : Heap} {F0 : Locs} {x0 : Pion.Bytes} {y0 : _} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.U32} (h0 : H.rep F0 x0 y0)  :
    Refines Γ H (_root_.quic.write_u32_be x0 x1 x2) (Px.quic.write_u32_be y0 x1 x2) (Ok F0 F0 H) := by
  unfold _root_.quic.write_u32_be Px.quic.write_u32_be; prefine
end Ref
