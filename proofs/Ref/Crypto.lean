import Reps.Crypto
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.crypto.aead_in_place_range_ok.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crypto.aead_in_place_range_ok x0 x1 x2) (Px.crypto.aead_in_place_range_ok x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.crypto.aead_in_place_range_ok Px.crypto.aead_in_place_range_ok; prefine
theorem _root_.Px.crypto.aead_seal_range_ok.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crypto.aead_seal_range_ok x0 x1 x2) (Px.crypto.aead_seal_range_ok x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.crypto.aead_seal_range_ok Px.crypto.aead_seal_range_ok; prefine
theorem _root_.Px.crypto.aead_alloc_len_ok.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crypto.aead_alloc_len_ok x0 x1) (Px.crypto.aead_alloc_len_ok x0 x1) (Ok .none .none H) := by
  unfold _root_.crypto.aead_alloc_len_ok Px.crypto.aead_alloc_len_ok; prefine
theorem _root_.Px.crypto.aead_open_range_ok.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crypto.aead_open_range_ok x0 x1 x2) (Px.crypto.aead_open_range_ok x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.crypto.aead_open_range_ok Px.crypto.aead_open_range_ok; prefine
theorem _root_.Px.crypto.blake2b_valid_out_len.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crypto.blake2b_valid_out_len x0) (Px.crypto.blake2b_valid_out_len x0) (Ok .none .none H) := by
  unfold _root_.crypto.blake2b_valid_out_len Px.crypto.blake2b_valid_out_len; prefine
theorem _root_.Px.crypto.blake2b_valid_key_len.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crypto.blake2b_valid_key_len x0) (Px.crypto.blake2b_valid_key_len x0) (Ok .none .none H) := by
  unfold _root_.crypto.blake2b_valid_key_len Px.crypto.blake2b_valid_key_len; prefine
theorem _root_.Px.crypto.blake2b_counter_add.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U64} {x2 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.crypto.blake2b_counter_add x0 x1 x2) (Px.crypto.blake2b_counter_add x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.crypto.blake2b_counter_add Px.crypto.blake2b_counter_add; prefine
theorem _root_.Px.crypto.blake2s_valid_out_len.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crypto.blake2s_valid_out_len x0) (Px.crypto.blake2s_valid_out_len x0) (Ok .none .none H) := by
  unfold _root_.crypto.blake2s_valid_out_len Px.crypto.blake2s_valid_out_len; prefine
theorem _root_.Px.crypto.blake2s_valid_key_len.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crypto.blake2s_valid_key_len x0) (Px.crypto.blake2s_valid_key_len x0) (Ok .none .none H) := by
  unfold _root_.crypto.blake2s_valid_key_len Px.crypto.blake2s_valid_key_len; prefine
theorem _root_.Px.crypto.blake2s_counter_add.ref {H : Heap} {x0 : Aeneas.Std.U32} {x1 : Aeneas.Std.U32} {x2 : Aeneas.Std.U32}   :
    Refines Γ H (_root_.crypto.blake2s_counter_add x0 x1 x2) (Px.crypto.blake2s_counter_add x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.crypto.blake2s_counter_add Px.crypto.blake2s_counter_add; prefine
theorem _root_.Px.crypto.blake3_valid_key_len.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crypto.blake3_valid_key_len x0) (Px.crypto.blake3_valid_key_len x0) (Ok .none .none H) := by
  unfold _root_.crypto.blake3_valid_key_len Px.crypto.blake3_valid_key_len; prefine
theorem _root_.Px.crypto.blake3_counter_inc.ref {H : Heap} {x0 : Aeneas.Std.U32} {x1 : Aeneas.Std.U32}   :
    Refines Γ H (_root_.crypto.blake3_counter_inc x0 x1) (Px.crypto.blake3_counter_inc x0 x1) (Ok .none .none H) := by
  unfold _root_.crypto.blake3_counter_inc Px.crypto.blake3_counter_inc; prefine
theorem _root_.Px.crypto.blake3_merge_count.ref {H : Heap} {x0 : Aeneas.Std.U32} {x1 : Aeneas.Std.U32}   :
    Refines Γ H (_root_.crypto.blake3_merge_count x0 x1) (Px.crypto.blake3_merge_count x0 x1) (Ok .none .none H) := by
  unfold _root_.crypto.blake3_merge_count Px.crypto.blake3_merge_count; prefine
theorem _root_.Px.crypto.blake3_block_flags.ref {H : Heap} {x0 : Aeneas.Std.U32} {x1 : Aeneas.Std.I32} {x2 : Bool}   :
    Refines Γ H (_root_.crypto.blake3_block_flags x0 x1 x2) (Px.crypto.blake3_block_flags x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.crypto.blake3_block_flags Px.crypto.blake3_block_flags; prefine
theorem _root_.Px.crypto.blake3_g.ref {H : Heap} {x0 : Aeneas.Std.U32} {x1 : Aeneas.Std.U32} {x2 : Aeneas.Std.U32} {x3 : Aeneas.Std.U32} {x4 : Aeneas.Std.U32} {x5 : Aeneas.Std.U32}   :
    Refines Γ H (_root_.crypto.blake3_g x0 x1 x2 x3 x4 x5) (Px.crypto.blake3_g x0 x1 x2 x3 x4 x5) (Ok .none .none H) := by
  unfold _root_.crypto.blake3_g Px.crypto.blake3_g; prefine
theorem _root_.Px.crypto.cc_rotl32.ref {H : Heap} {x0 : Aeneas.Std.U32} {x1 : Aeneas.Std.U32}   :
    Refines Γ H (_root_.crypto.cc_rotl32 x0 x1) (Px.crypto.cc_rotl32 x0 x1) (Ok .none .none H) := by
  unfold _root_.crypto.cc_rotl32 Px.crypto.cc_rotl32; prefine
theorem _root_.Px.crypto.chacha20_counter_fits.ref {H : Heap} {x0 : Aeneas.Std.U32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crypto.chacha20_counter_fits x0 x1) (Px.crypto.chacha20_counter_fits x0 x1) (Ok .none .none H) := by
  unfold _root_.crypto.chacha20_counter_fits Px.crypto.chacha20_counter_fits; prefine
theorem _root_.Px.crypto.poly1305_clamp_r.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U64} {x2 : Aeneas.Std.U64} {x3 : Aeneas.Std.U64} {x4 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.crypto.poly1305_clamp_r x0 x1 x2 x3 x4) (Px.crypto.poly1305_clamp_r x0 x1 x2 x3 x4) (Ok .none .none H) := by
  unfold _root_.crypto.poly1305_clamp_r Px.crypto.poly1305_clamp_r; prefine
theorem _root_.Px.crypto.poly1305_final_reduce.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U64} {x2 : Aeneas.Std.U64} {x3 : Aeneas.Std.U64} {x4 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.crypto.poly1305_final_reduce x0 x1 x2 x3 x4) (Px.crypto.poly1305_final_reduce x0 x1 x2 x3 x4) (Ok .none .none H) := by
  unfold _root_.crypto.poly1305_final_reduce Px.crypto.poly1305_final_reduce; prefine
theorem _root_.Px.crypto.poly1305_final_reduce_mut.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U64} {x2 : Aeneas.Std.U64} {x3 : Aeneas.Std.U64} {x4 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.crypto.poly1305_final_reduce_mut x0 x1 x2 x3 x4) (Px.crypto.poly1305_final_reduce_mut x0 x1 x2 x3 x4) (Ok .none .none H) := by
  unfold _root_.crypto.poly1305_final_reduce_mut Px.crypto.poly1305_final_reduce_mut; prefine
theorem _root_.Px.crypto.ct_diff_acc.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crypto.ct_diff_acc x0 x1 x2) (Px.crypto.ct_diff_acc x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.crypto.ct_diff_acc Px.crypto.ct_diff_acc; prefine
theorem _root_.Px.crypto.drbg_range_ok.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32} {x2 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crypto.drbg_range_ok x0 x1 x2) (Px.crypto.drbg_range_ok x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.crypto.drbg_range_ok Px.crypto.drbg_range_ok; prefine
theorem _root_.Px.crypto.drbg_chunk_len.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crypto.drbg_chunk_len x0) (Px.crypto.drbg_chunk_len x0) (Ok .none .none H) := by
  unfold _root_.crypto.drbg_chunk_len Px.crypto.drbg_chunk_len; prefine
theorem _root_.Px.crypto.fe_add.ref {H : Heap} {x0 : _root_.crypto.Fe} {x1 : _root_.crypto.Fe}   :
    Refines Γ H (_root_.crypto.fe_add x0 x1) (Px.crypto.fe_add x0 x1) (Ok .none .none H) := by
  unfold _root_.crypto.fe_add Px.crypto.fe_add; prefine
theorem _root_.Px.crypto.fe_sub.ref {H : Heap} {x0 : _root_.crypto.Fe} {x1 : _root_.crypto.Fe}   :
    Refines Γ H (_root_.crypto.fe_sub x0 x1) (Px.crypto.fe_sub x0 x1) (Ok .none .none H) := by
  unfold _root_.crypto.fe_sub Px.crypto.fe_sub; prefine
theorem _root_.Px.crypto.fe_cmov.ref {H : Heap} {x0 : _root_.crypto.Fe} {x1 : _root_.crypto.Fe} {x2 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.crypto.fe_cmov x0 x1 x2) (Px.crypto.fe_cmov x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.crypto.fe_cmov Px.crypto.fe_cmov; prefine
theorem _root_.Px.crypto.fe_mul.ref {H : Heap} {x0 : _root_.crypto.Fe} {x1 : _root_.crypto.Fe}   :
    Refines Γ H (_root_.crypto.fe_mul x0 x1) (Px.crypto.fe_mul x0 x1) (Ok .none .none H) := by
  unfold _root_.crypto.fe_mul Px.crypto.fe_mul; prefine
theorem _root_.Px.crypto.fe_sq.ref {H : Heap} {x0 : _root_.crypto.Fe}   :
    Refines Γ H (_root_.crypto.fe_sq x0) (Px.crypto.fe_sq x0) (Ok .none .none H) := by
  unfold _root_.crypto.fe_sq Px.crypto.fe_sq; prefine
theorem _root_.Px.crypto.ct_eq_nibble.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crypto.ct_eq_nibble x0 x1) (Px.crypto.ct_eq_nibble x0 x1) (Ok .none .none H) := by
  unfold _root_.crypto.ct_eq_nibble Px.crypto.ct_eq_nibble; prefine
theorem _root_.Px.crypto.hex_nibble_val.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crypto.hex_nibble_val x0) (Px.crypto.hex_nibble_val x0) (Ok .none .none H) := by
  unfold _root_.crypto.hex_nibble_val Px.crypto.hex_nibble_val; prefine
theorem _root_.Px.crypto.hkdf_sha256_blocks.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crypto.hkdf_sha256_blocks x0) (Px.crypto.hkdf_sha256_blocks x0) (Ok .none .none H) := by
  unfold _root_.crypto.hkdf_sha256_blocks Px.crypto.hkdf_sha256_blocks; prefine
theorem _root_.Px.crypto.hkdf_sha1_valid_len.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crypto.hkdf_sha1_valid_len x0) (Px.crypto.hkdf_sha1_valid_len x0) (Ok .none .none H) := by
  unfold _root_.crypto.hkdf_sha1_valid_len Px.crypto.hkdf_sha1_valid_len; prefine
theorem _root_.Px.crypto.hkdf_sha1_blocks.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crypto.hkdf_sha1_blocks x0) (Px.crypto.hkdf_sha1_blocks x0) (Ok .none .none H) := by
  unfold _root_.crypto.hkdf_sha1_blocks Px.crypto.hkdf_sha1_blocks; prefine
theorem _root_.Px.crypto.rsa_pss_em_len_ok.ref {H : Heap} {x0 : Aeneas.Std.I32} {x1 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crypto.rsa_pss_em_len_ok x0 x1) (Px.crypto.rsa_pss_em_len_ok x0 x1) (Ok .none .none H) := by
  unfold _root_.crypto.rsa_pss_em_len_ok Px.crypto.rsa_pss_em_len_ok; prefine
theorem _root_.Px.crypto.salsa20_is_valid_key_len.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crypto.salsa20_is_valid_key_len x0) (Px.crypto.salsa20_is_valid_key_len x0) (Ok .none .none H) := by
  unfold _root_.crypto.salsa20_is_valid_key_len Px.crypto.salsa20_is_valid_key_len; prefine
theorem _root_.Px.crypto.salsa20_counter_fits.ref {H : Heap} {x0 : Aeneas.Std.U64} {x1 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.crypto.salsa20_counter_fits x0 x1) (Px.crypto.salsa20_counter_fits x0 x1) (Ok .none .none H) := by
  unfold _root_.crypto.salsa20_counter_fits Px.crypto.salsa20_counter_fits; prefine
theorem _root_.Px.crypto.x25519_clamp_low_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crypto.x25519_clamp_low_byte x0) (Px.crypto.x25519_clamp_low_byte x0) (Ok .none .none H) := by
  unfold _root_.crypto.x25519_clamp_low_byte Px.crypto.x25519_clamp_low_byte; prefine
theorem _root_.Px.crypto.x25519_clamp_high_byte.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crypto.x25519_clamp_high_byte x0) (Px.crypto.x25519_clamp_high_byte x0) (Ok .none .none H) := by
  unfold _root_.crypto.x25519_clamp_high_byte Px.crypto.x25519_clamp_high_byte; prefine
theorem _root_.Px.crypto.fe_cswap_pair.ref {H : Heap} {x0 : _root_.crypto.Fe} {x1 : _root_.crypto.Fe} {x2 : Aeneas.Std.I64}   :
    Refines Γ H (_root_.crypto.fe_cswap_pair x0 x1 x2) (Px.crypto.fe_cswap_pair x0 x1 x2) (Ok .none .none H) := by
  unfold _root_.crypto.fe_cswap_pair Px.crypto.fe_cswap_pair; prefine
theorem _root_.Px.crypto.xchacha20_is_valid_nonce_len.ref {H : Heap} {x0 : Aeneas.Std.I32}   :
    Refines Γ H (_root_.crypto.xchacha20_is_valid_nonce_len x0) (Px.crypto.xchacha20_is_valid_nonce_len x0) (Ok .none .none H) := by
  unfold _root_.crypto.xchacha20_is_valid_nonce_len Px.crypto.xchacha20_is_valid_nonce_len; prefine
end Ref
