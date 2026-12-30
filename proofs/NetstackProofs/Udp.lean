import Models.Netstack
import PionLean.Lemmas

open Aeneas Aeneas.Std Result
open netstack

namespace NetstackProofs

private theorem add_val (a b : I32)
    (lo : -2147483648 ≤ a.val + b.val) (hi : a.val + b.val ≤ 2147483647) :
    (Pion.I32.add a b).val = a.val + b.val := by
  rw [Pion.I32.add, I32.wrapping_add_val_eq]
  change (a.val + b.val).bmod 4294967296 = _
  apply Int.bmod_eq_of_le <;> omega

private theorem sub_val (a b : I32)
    (lo : -2147483648 ≤ a.val - b.val) (hi : a.val - b.val ≤ 2147483647) :
    (Pion.I32.sub a b).val = a.val - b.val := by
  rw [Pion.I32.sub, I32.wrapping_sub_val_eq]
  change (a.val - b.val).bmod 4294967296 = _
  apply Int.bmod_eq_of_le <;> omega

private theorem value_eq (a b : I32) (h : a.val = b.val) : a = b := by
  exact (I32.eq_equiv_bv_eq a b).mpr (BitVec.eq_of_toInt_eq h)

private theorem result_bind_ok {x : Result α} {f : α → Result β} {y : β} :
    Aeneas.Std.bind x f = ok y ↔ ∃ a, x = ok a ∧ f a = ok y := by
  cases x <;> simp [bind_ok, bind_vis, bind_div]
private theorem do_bind_ok {x : Result α} {f : α → Result β} {y : β} :
    (do let a ← x; f a) = ok y ↔ ∃ a, x = ok a ∧ f a = ok y :=
  result_bind_ok

private theorem set_list {packet out : Pion.Bytes} {offset : I32} {byte : U8}
    (h : packet.set offset byte = ok out) :
    0 ≤ offset.val ∧ offset.val.toNat < packet.val.length ∧
      out.val = packet.val.set offset.val.toNat byte := by
  unfold Pion.Bytes.set Pion.listSet at h
  split at h
  · rename_i bounds
    simp only [bind_ok, ok.injEq] at h
    exact ⟨bounds.1, (Int.toNat_lt bounds.1).mpr bounds.2, congrArg Pion.Bytes.val h.symm⟩
  · simp only [bind_fail] at h
    change vis _ _ = ok out at h
    simp at h

def highByte (x : I32) : U8 := Pion.I32.to_byte (⟨x.bv.sshiftRight 8⟩ : I32)
def lowByte (x : I32) : U8 := Pion.I32.to_byte x

private theorem put16_list {packet out : Pion.Bytes} {offset value : I32}
    (h : put_u16 packet offset value = ok out) :
    0 ≤ offset.val ∧ offset.val + 1 < packet.val.length ∧
      out.val = (packet.val.set offset.val.toNat (highByte value)).set
        (offset.val.toNat + 1) (lowByte value) := by
  unfold put_u16 at h
  have shift : Pion.I32.shr value 8#i32 = ok ⟨value.bv.sshiftRight 8⟩ := by
    simp [Pion.I32.shr_if]
  rw [shift, bind_ok] at h
  simp only [result_bind_ok, ok.injEq, exists_eq_right] at h
  obtain ⟨middle, h₁, h₂⟩ := h
  obtain ⟨lo, hi, e₁⟩ := set_list h₁
  obtain ⟨lo', hi', e₂⟩ := set_list h₂
  have maxOffset : offset.val ≤ 2147483647 := by
    have := BitVec.toInt_lt (x := offset.bv)
    exact Int.le_of_lt_add_one this
  have next : (Pion.I32.add offset 1#i32).val = offset.val + 1 := by
    have notMax : offset.val ≠ 2147483647 := by
      intro eq
      have eo := value_eq offset 2147483647#i32 eq
      subst offset
      exact (by decide : ¬ 0 ≤ (Pion.I32.add 2147483647#i32 1#i32).val) lo'
    exact add_val offset 1#i32 (by change -2147483648 ≤ offset.val + 1; omega)
      (by change offset.val + 1 ≤ 2147483647; omega)
  rw [e₁, List.length_set, next] at hi'
  refine ⟨lo, by omega, ?_⟩
  rw [e₂, e₁, next, highByte, lowByte]
  congr 1
  omega
/-- A successful sizing decision gives a whole datagram that fits the MTU and IP length fields. -/
private theorem packet_size_bounded (ipLen payload mtu total : I32)
    (h : udp_packet_size ipLen payload mtu = ok (some total)) :
    (ipLen.val = 20 ∨ ipLen.val = 40) ∧ 0 ≤ payload.val ∧
      total.val = ipLen.val + 8 + payload.val ∧ total.val ≤ mtu.val ∧ total.val ≤ 65535 := by
  unfold udp_packet_size at h
  split at h
  · simp only [ok.injEq, reduceCtorEq] at h
  · rename_i checks
    simp only [Bool.or_eq_true, Bool.and_eq_true, bne_iff_ne, decide_eq_true_eq] at checks
    push Not at checks
    obtain ⟨⟨⟨⟨family, lowerMtu⟩, upperMtu⟩, nonneg⟩, upperPayload⟩ := checks
    have header : ipLen.val = 20 ∨ ipLen.val = 40 := by
      by_cases e : ipLen = 20#i32
      · exact Or.inl (by rw [e]; rfl)
      · exact Or.inr (by rw [family e]; rfl)
    have h8 : (8#i32 : I32).val = 8 := rfl
    have hmax : (65535#i32 : I32).val = 65535 := rfl
    have hzero : (0#i32 : I32).val = 0 := rfl
    have headerBytes := add_val ipLen 8#i32 (by omega) (by omega)
    change _ ≤ mtu.val at lowerMtu
    change mtu.val ≤ (65535#i32 : I32).val at upperMtu
    change (0#i32 : I32).val ≤ payload.val at nonneg
    change payload.val ≤ (Pion.I32.sub (Pion.I32.sub mtu ipLen) 8#i32).val at upperPayload
    have remaining := sub_val mtu ipLen (by omega) (by omega)
    have room := sub_val (Pion.I32.sub mtu ipLen) 8#i32 (by omega) (by omega)
    have size := add_val (Pion.I32.add ipLen 8#i32) payload (by omega) (by omega)
    simp only [ok.injEq, Option.some.injEq] at h
    rw [h] at size
    exact ⟨header, by omega, by omega, by omega, by omega⟩


def wordBytes (word : U32) : List U8 :=
  let upper := Pion.U32.to_int (⟨word.bv >>> 16⟩ : U32)
  let lower := Pion.U32.to_int word
  [highByte upper, lowByte upper, highByte lower, lowByte lower]

def sourceBytes : IpAddress → List U8
  | .V4 a => wordBytes a
  | .V6 a b c d => wordBytes a ++ wordBytes b ++ wordBytes c ++ wordBytes d

private def writeBytes (packet : List U8) (offset : Nat) (bytes : List U8) : List U8 :=
  match bytes with
  | [] => packet
  | b :: rest => writeBytes (packet.set offset b) (offset + 1) rest

private theorem writeBytes_length (packet bytes : List U8) (offset : Nat) :
    (writeBytes packet offset bytes).length = packet.length := by
  induction bytes generalizing packet offset with
  | nil => rfl
  | cons b rest ih => simp [writeBytes, ih]
private theorem writeBytes_append (packet a b : List U8) (offset : Nat) :
    writeBytes packet offset (a ++ b) =
      writeBytes (writeBytes packet offset a) (offset + a.length) b := by
  induction a generalizing packet offset with
  | nil => simp [writeBytes]
  | cons first rest ih =>
    simp only [List.cons_append, writeBytes, ih, List.length_cons]
    congr 1
    omega

private theorem writeBytes_at (packet bytes : List U8) (offset : Nat) (i : Nat)
    (fits : offset + bytes.length ≤ packet.length) (inside : i < bytes.length) :
    (writeBytes packet offset bytes)[offset + i]? = bytes[i]? := by
  induction bytes generalizing packet offset i with
  | nil => simp at inside
  | cons b rest ih =>
    rw [writeBytes]
    cases i with
    | zero =>
      clear ih
      have before : ∀ (tail input : List U8) (start index : Nat), index < start →
          (writeBytes input start tail)[index]? = input[index]? := by
        intro tail
        induction tail with
        | nil => intros; rfl
        | cons item more rec =>
          intro input start index h
          rw [writeBytes, rec _ _ _ (by omega), List.getElem?_set_ne (by omega)]
      simp only [Nat.add_zero, List.getElem?_cons_zero]
      rw [before _ _ _ _ (by omega), List.getElem?_set_self (by simp at fits; omega)]
    | succ j =>
      have eq : offset + j.succ = offset + 1 + j := by omega
      rw [eq, ih _ _ _ (by simp at fits ⊢; omega) (by simpa using inside)]
      rfl

private theorem put32_list {packet out : Pion.Bytes} {offset : I32} {value : U32}
    (range : 0 ≤ offset.val ∧ offset.val ≤ 40)
    (h : put_u32 packet offset value = ok out) :
    out.val = writeBytes packet.val offset.val.toNat (wordBytes value) := by
  unfold put_u32 at h
  have shift : Pion.U32.shr value 16#u32 = ok (⟨value.bv >>> 16⟩ : U32) := by
    simp [Pion.U32.shr_if]
  rw [shift, bind_ok] at h
  simp only [result_bind_ok, ok.injEq, exists_eq_right] at h
  obtain ⟨middle, h₁, h₂⟩ := h
  have a := (put16_list h₁).2.2
  have b := (put16_list h₂).2.2
  have next := add_val offset 2#i32 (by change -2147483648 ≤ offset.val + 2; omega)
    (by change offset.val + 2 ≤ 2147483647; omega)
  rw [b, a, next]
  have n : (offset.val + (2#i32 : I32).val).toNat = offset.val.toNat + 2 := by
    change (offset.val + 2).toNat = _; omega
  rw [n]
  simp only [wordBytes, writeBytes]

private theorem putSource_list {packet out : Pion.Bytes} {source : IpAddress}
    {offset : I32} (range : 0 ≤ offset.val ∧ offset.val ≤ 24)
    (h : put_address packet offset source = ok out) :
    out.val = writeBytes packet.val offset.val.toNat (sourceBytes source) := by
  cases source with
  | V4 a =>
    unfold put_address at h
    simpa [sourceBytes] using put32_list (by omega) (by simpa using h)
  | V6 a b c d =>
    unfold put_address at h
    simp only [result_bind_ok, ok.injEq, exists_eq_right] at h
    obtain ⟨p₁, w₁, p₂, w₂, p₃, w₃, w₄⟩ := h
    have n₁ := add_val offset 4#i32 (by change -2147483648 ≤ offset.val + 4; omega)
      (by change offset.val + 4 ≤ 2147483647; omega)
    have n₂ := add_val offset 8#i32 (by change -2147483648 ≤ offset.val + 8; omega)
      (by change offset.val + 8 ≤ 2147483647; omega)
    have n₃ := add_val offset 12#i32 (by change -2147483648 ≤ offset.val + 12; omega)
      (by change offset.val + 12 ≤ 2147483647; omega)
    change (Pion.I32.add offset 4#i32).val = offset.val + 4 at n₁
    change (Pion.I32.add offset 8#i32).val = offset.val + 8 at n₂
    change (Pion.I32.add offset 12#i32).val = offset.val + 12 at n₃
    have o₁ : (Pion.I32.add offset 4#i32).val.toNat = offset.val.toNat + 4 := by rw [n₁]; omega
    have o₂ : (Pion.I32.add offset 8#i32).val.toNat = offset.val.toNat + 8 := by rw [n₂]; omega
    have o₃ : (Pion.I32.add offset 12#i32).val.toNat = offset.val.toNat + 12 := by rw [n₃]; omega
    rw [put32_list (by rw [n₃]; omega) w₄, put32_list (by rw [n₂]; omega) w₃,
      put32_list (by rw [n₁]; omega) w₂, put32_list (by omega) w₁, o₁, o₂, o₃]
    simp only [sourceBytes, writeBytes_append, List.length_append,
      show ∀ x, (wordBytes x).length = 4 from fun _ => rfl]


private theorem writeBytes_outside (packet bytes : List U8) (offset i : Nat)
    (outside : i < offset ∨ offset + bytes.length ≤ i) :
    (writeBytes packet offset bytes)[i]? = packet[i]? := by
  induction bytes generalizing packet offset with
  | nil => rfl
  | cons b rest ih =>
    rw [writeBytes, ih, List.getElem?_set_ne]
    · simp only [List.length_cons] at outside
      omega
    · simp only [List.length_cons] at outside
      omega

private theorem port_at {packet out : Pion.Bytes} {offset port : I32}
    (h : put_u16 packet offset port = ok out) (i : Nat) (inside : i < 2) :
    out.val[offset.val.toNat + i]? = [highByte port, lowByte port][i]? := by
  obtain ⟨lo, hi, step⟩ := put16_list h
  rw [step]
  exact writeBytes_at packet.val [highByte port, lowByte port] offset.val.toNat i
    (by change offset.val.toNat + 2 ≤ packet.val.length; omega) inside

private theorem port_outside {packet out : Pion.Bytes} {offset port : I32}
    (h : put_u16 packet offset port = ok out) (i : Nat)
    (outside : i < offset.val.toNat ∨ offset.val.toNat + 2 ≤ i) :
    out.val[i]? = packet.val[i]? := by
  rw [(put16_list h).2.2]
  exact writeBytes_outside packet.val [highByte port, lowByte port] offset.val.toNat i outside

private theorem address_outside {packet out : Pion.Bytes} {offset : I32} {address : IpAddress}
    (range : 0 ≤ offset.val ∧ offset.val ≤ 24)
    (h : put_address packet offset address = ok out) (i : Nat)
    (outside : i < offset.val.toNat) : out.val[i]? = packet.val[i]? := by
  rw [putSource_list range h]
  exact writeBytes_outside _ _ _ _ (.inl outside)

private theorem length_value {packet : Pion.Bytes} {size : I32}
    (h : packet.length = ok size) : size.val = packet.val.length := by
  unfold Pion.Bytes.length Pion.lengthOf at h
  split at h
  · simp only [ok.injEq] at h
    rw [← h]
    simp
  · change vis _ _ = ok size at h
    simp at h

private theorem header_checks (packet : Pion.Bytes) (src dst : IpAddress) (n total : I32)
    (header : ip_header_size src dst = ok n)
    (family : n = 20#i32 ∨ n = 40#i32)
    (len : packet.length = ok total)
    (bounds : n.val + 8 ≤ total.val ∧ total.val ≤ 65535) :
    let payload := Pion.I32.sub total n
    write_ip_header_into packet src dst 17#i32 payload 64#i32 =
      (if n = 20#i32 then do
        let p ← packet.set 0#i32 (Pion.I32.to_byte 69#i32)
        let p ← p.set 1#i32 (Pion.I32.to_byte 0#i32)
        let p ← put_u16 p 2#i32 total
        let p ← put_u16 p 4#i32 0#i32
        let p ← put_u16 p 6#i32 16384#i32
        let p ← p.set 8#i32 (Pion.I32.to_byte 64#i32)
        let p ← p.set 9#i32 (Pion.I32.to_byte 17#i32)
        let p ← put_u16 p 10#i32 0#i32
        let p ← put_address p 12#i32 src
        let p ← put_address p 16#i32 dst
        let checksum ← checksum_bytes p 0#i32 20#i32 0#i32
        let p ← put_u16 p 10#i32 checksum
        ok (none, p)
      else do
        let p ← put_u32 packet 0#i32 1610612736#u32
        let p ← put_u16 p 4#i32 payload
        let p ← p.set 6#i32 (Pion.I32.to_byte 17#i32)
        let p ← p.set 7#i32 (Pion.I32.to_byte 64#i32)
        let p ← put_address p 8#i32 src
        let p ← put_address p 24#i32 dst
        ok (none, p)) := by
  dsimp only
  have size : n.val = 20 ∨ n.val = 40 := by rcases family with rfl | rfl <;> decide
  have sub := sub_val total n (by omega) (by omega)
  have sum := add_val n (Pion.I32.sub total n) (by omega) (by omega)
  have exactSize : Pion.I32.add n (Pion.I32.sub total n) = total :=
    value_eq _ total (by rw [sum, sub]; omega)
  have lower : ¬ Pion.I32.sub total n < 0#i32 := by
    change ¬ (Pion.I32.sub total n).val < (0#i32 : I32).val
    have eq : (0#i32 : I32).val = 0 := rfl
    omega
  have upper : ¬ 65535#i32 < Pion.I32.sub total n := by
    change ¬ (65535#i32 : I32).val < (Pion.I32.sub total n).val
    have eq : (65535#i32 : I32).val = 65535 := rfl
    omega
  have mtu : ¬ 65535#i32 < total := by
    change ¬ (65535#i32 : I32).val < total.val
    have eq : (65535#i32 : I32).val = 65535 := rfl
    omega
  unfold write_ip_header_into
  rw [header, bind_ok]
  rw [exactSize]
  rcases family with rfl | rfl <;>
    simp only [Bool.or_eq_true, Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq, lower, upper, mtu,
      show ¬ (17#i32 : I32) < 0#i32 by decide,
      show ¬ (255#i32 : I32) < 17#i32 by decide, show ¬ (64#i32 : I32) < 0#i32 by decide,
      show ¬ (255#i32 : I32) < 64#i32 by decide, show (20#i32 : I32) ≠ 0#i32 by decide,
      show (40#i32 : I32) ≠ 0#i32 by decide, show (40#i32 : I32) ≠ 20#i32 by decide,
      or_false, and_false, ite_false, ite_true, len, bind_ok, lt_irrefl]


private theorem set_length {p q : Pion.Bytes} {offset : I32} {b : U8}
    (h : p.set offset b = ok q) : q.val.length = p.val.length := by
  rw [(set_list h).2.2, List.length_set]
private theorem put16_length {p q : Pion.Bytes} {offset value : I32}
    (h : put_u16 p offset value = ok q) : q.val.length = p.val.length := by
  rw [(put16_list h).2.2, List.length_set, List.length_set]
def sourceOffset (n : I32) : Nat := if n = 20#i32 then 12 else 8

private theorem header_source (packet ipPacket : Pion.Bytes) (src dst : IpAddress) (n total : I32)
    (header : ip_header_size src dst = ok n)
    (family : n = 20#i32 ∨ n = 40#i32)
    (len : packet.length = ok total)
    (bounds : n.val + 8 ≤ total.val ∧ total.val ≤ 65535)
    (write : write_ip_header_into packet src dst 17#i32 (Pion.I32.sub total n) 64#i32 =
      ok (none, ipPacket)) :
    ipPacket.val.length = packet.val.length ∧ sourceOffset n + (sourceBytes src).length ≤ n.val.toNat ∧
      ∀ i < (sourceBytes src).length, ipPacket.val[sourceOffset n + i]? = (sourceBytes src)[i]? := by
  rw [header_checks packet src dst n total header family len bounds] at write
  have packetLen := length_value len
  rcases family with rfl | rfl
  · have srcLen : (sourceBytes src).length = 4 := by
      cases src <;> cases dst <;> simp [ip_header_size, sourceBytes, wordBytes] at header ⊢
    rw [ite_eq_left rfl] at write
    simp only [do_bind_ok, ok.injEq, Prod.mk.injEq, true_and, exists_eq_right] at write
    obtain ⟨p₁, w₁, p₂, w₂, p₃, w₃, p₄, w₄, p₅, w₅, p₆, w₆, p₇, w₇, before, w₈,
      withSrc, wSrc, withDst, wDst, sum, _, wSum⟩ := write
    have a := putSource_list (by decide) wSrc
    have b := putSource_list (by decide) wDst
    have prefixLen : before.val.length = packet.val.length := by
      rw [put16_length w₈, set_length w₇, set_length w₆, put16_length w₅, put16_length w₄,
        put16_length w₃, set_length w₂, set_length w₁]
    refine ⟨?_, by rw [srcLen]; decide, ?_⟩
    · rw [put16_length wSum, b, writeBytes_length, a, writeBytes_length, prefixLen]
    · intro i inside
      change ipPacket.val[12 + i]? = _
      rw [port_outside wSum _ (by right; change 10 + 2 ≤ 12 + i; omega),
        address_outside (by decide) wDst _ (by change 12 + i < 16; omega), a]
      exact writeBytes_at before.val (sourceBytes src) 12 i (by
        have h : (20#i32 : I32).val = 20 := rfl
        omega) inside
  · have srcLen : (sourceBytes src).length = 16 := by
      cases src <;> cases dst <;> simp [ip_header_size, sourceBytes, wordBytes] at header ⊢
    simp only [ite_eq_right (by decide : (40#i32 : I32) ≠ 20#i32), do_bind_ok, ok.injEq,
      Prod.mk.injEq, true_and, exists_eq_right] at write
    obtain ⟨p₁, w₁, p₂, w₂, p₃, w₃, before, w₄, withSrc, wSrc, wDst⟩ := write
    have a := putSource_list (by decide) wSrc
    have b := putSource_list (by decide) wDst
    have prefixLen : before.val.length = packet.val.length := by
      rw [set_length w₄, set_length w₃, put16_length w₂, put32_list (by decide) w₁, writeBytes_length]
    refine ⟨?_, by rw [srcLen]; decide, ?_⟩
    · rw [b, writeBytes_length, a, writeBytes_length, prefixLen]
    · intro i inside
      change ipPacket.val[8 + i]? = _
      rw [address_outside (by decide) wDst _ (by change 8 + i < 24; omega), a]
      exact writeBytes_at before.val (sourceBytes src) 8 i (by
        have h : (40#i32 : I32).val = 40 := rfl
        omega) inside

private theorem finish_steps (packet out : Pion.Bytes) (src dst : Endpoint) (n total : I32)
    (header : ip_header_size src.address dst.address = ok n) (len : packet.length = ok total)
    (family : n = 20#i32 ∨ n = 40#i32)
    (bounds : n.val + 8 ≤ total.val ∧ total.val ≤ 65535)
    (success : encode_udp_headers packet src dst = ok out) :
    ∃ ipPacket srcPacket dstPacket lenPacket clearPacket sumOpt,
      write_ip_header_into packet src.address dst.address 17#i32 (Pion.I32.sub total n) 64#i32 =
        ok (none, ipPacket) ∧
      put_u16 ipPacket n src.port = ok srcPacket ∧
      put_u16 srcPacket (Pion.I32.add n 2#i32) dst.port = ok dstPacket ∧
      put_u16 dstPacket (Pion.I32.add n 4#i32) (Pion.I32.sub total n) = ok lenPacket ∧
      put_u16 lenPacket (Pion.I32.add n 6#i32) 0#i32 = ok clearPacket ∧
      transport_checksum clearPacket ⟨src.address, dst.address, 17#i32, 64#i32, n, total⟩ = ok sumOpt ∧
      put_u16 clearPacket (Pion.I32.add n 6#i32)
        (if sumOpt.getD 0#i32 = 0#i32 then 65535#i32 else sumOpt.getD 0#i32) = ok out := by
  unfold encode_udp_headers at success
  rw [header, bind_ok, len, bind_ok] at success
  obtain ⟨⟨err, ipPacket⟩, ipWrite, rest⟩ := result_bind_ok.mp success
  dsimp only at rest
  obtain ⟨srcPacket, srcWrite, rest⟩ := do_bind_ok.mp rest
  obtain ⟨dstPacket, dstWrite, rest⟩ := do_bind_ok.mp rest
  obtain ⟨lenPacket, lenWrite, rest⟩ := do_bind_ok.mp rest
  obtain ⟨clearPacket, clearWrite, rest⟩ := do_bind_ok.mp rest
  obtain ⟨sumOpt, computed, rest⟩ := do_bind_ok.mp rest
  obtain ⟨sum, val, rest⟩ := do_bind_ok.mp rest
  obtain ⟨field, fieldVal, rest⟩ := do_bind_ok.mp rest
  obtain ⟨out', checksumWrite, final⟩ := do_bind_ok.mp rest
  simp only [ok.injEq] at final
  subst out'
  have valid : err = none := by
    rw [header_checks packet src.address dst.address n total header family len bounds] at ipWrite
    split at ipWrite <;>
      simp only [do_bind_ok, ok.injEq, Prod.mk.injEq] at ipWrite <;> tauto
  subst err
  have sumEq : sum = sumOpt.getD 0#i32 := by
    cases sumOpt <;> simpa only [Option.getD, ok.injEq] using val.symm
  have fieldEq : field = (if sum = 0#i32 then 65535#i32 else sum) := by
    simpa only [udp_checksum_field, ok.injEq] using fieldVal.symm
  rw [fieldEq, sumEq] at checksumWrite
  exact ⟨ipPacket, srcPacket, dstPacket, lenPacket, clearPacket, sumOpt, ipWrite, srcWrite,
    dstWrite, lenWrite, clearWrite, computed, checksumWrite⟩
private theorem udpOffsets (n : I32) (family : n = 20#i32 ∨ n = 40#i32) :
    (Pion.I32.add n 2#i32).val.toNat = n.val.toNat + 2 ∧
    (Pion.I32.add n 4#i32).val.toNat = n.val.toNat + 4 ∧
    (Pion.I32.add n 6#i32).val.toNat = n.val.toNat + 6 := by
  rcases family with rfl | rfl <;> decide

/-- The final packet carries the requested address and both ports in network byte order. -/
theorem udp_source_exact (packet out : Pion.Bytes) (src dst : Endpoint) (n total : I32)
    (header : ip_header_size src.address dst.address = ok n) (len : packet.length = ok total)
    (family : n = 20#i32 ∨ n = 40#i32)
    (bounds : n.val + 8 ≤ total.val ∧ total.val ≤ 65535)
    (success : encode_udp_headers packet src dst = ok out) :
    (∀ i < (sourceBytes src.address).length,
      out.val[sourceOffset n + i]? = (sourceBytes src.address)[i]?) ∧
    (∀ i < 2, out.val[n.val.toNat + i]? = [highByte src.port, lowByte src.port][i]?) ∧
    (∀ i < 2, out.val[n.val.toNat + 2 + i]? = [highByte dst.port, lowByte dst.port][i]?) := by
  obtain ⟨ipPacket, _, _, _, _, _, ipWrite, srcWrite, dstWrite, lenWrite, clearWrite, _, sumWrite⟩ :=
    finish_steps packet out src dst n total header len family bounds success
  obtain ⟨_, addrFits, addrAt⟩ := header_source packet ipPacket src.address dst.address n total
    header family len bounds ipWrite
  obtain ⟨d, l, c⟩ := udpOffsets n family
  refine ⟨?_, ?_, ?_⟩
  · intro i hi
    rw [port_outside sumWrite _ (by rw [c]; omega), port_outside clearWrite _ (by rw [c]; omega),
      port_outside lenWrite _ (by rw [l]; omega), port_outside dstWrite _ (by rw [d]; omega),
      port_outside srcWrite _ (by omega)]
    exact addrAt i hi
  · intro i hi
    rw [port_outside sumWrite _ (by rw [c]; omega), port_outside clearWrite _ (by rw [c]; omega),
      port_outside lenWrite _ (by rw [l]; omega), port_outside dstWrite _ (by rw [d]; omega)]
    exact port_at srcWrite i hi
  · intro i hi
    rw [port_outside sumWrite _ (by rw [c]; omega), port_outside clearWrite _ (by rw [c]; omega),
      port_outside lenWrite _ (by rw [l]; omega), ← d]
    exact port_at dstWrite i hi

/-- The encoded packet retains the length of its MTU-checked allocation. -/
theorem udp_length_bounded (packet out : Pion.Bytes) (src dst : Endpoint) (n payload mtu total : I32)
    (header : ip_header_size src.address dst.address = ok n) (len : packet.length = ok total)
    (size : udp_packet_size n payload mtu = ok (some total))
    (success : encode_udp_headers packet src dst = ok out) :
    out.val.length = n.val + 8 + payload.val ∧ out.val.length ≤ mtu.val ∧ out.val.length ≤ 65535 := by
  obtain ⟨family, nonneg, totalEq, mtuBound, maxBound⟩ := packet_size_bounded n payload mtu total size
  have bounds : n.val + 8 ≤ total.val ∧ total.val ≤ 65535 := ⟨by omega, maxBound⟩
  have family' : n = 20#i32 ∨ n = 40#i32 := by
    rcases family with h | h
    · exact .inl (value_eq _ _ h)
    · exact .inr (value_eq _ _ h)
  obtain ⟨ipPacket, _, _, _, _, _, ipWrite, srcWrite, dstWrite, lenWrite, clearWrite, _, sumWrite⟩ :=
    finish_steps packet out src dst n total header len family' bounds success
  have hdr := (header_source packet ipPacket src.address dst.address n total header family' len bounds ipWrite).1
  rw [put16_length sumWrite, put16_length clearWrite, put16_length lenWrite, put16_length dstWrite,
    put16_length srcWrite, hdr, ← length_value len]
  exact ⟨totalEq, mtuBound, by have h := length_value len; omega⟩

/-- Compute the checksum over the output with its checksum field set to zero. -/
theorem udp_checksum_encoding (packet out : Pion.Bytes) (src dst : Endpoint) (n total : I32)
    (header : ip_header_size src.address dst.address = ok n) (len : packet.length = ok total)
    (family : n = 20#i32 ∨ n = 40#i32)
    (bounds : n.val + 8 ≤ total.val ∧ total.val ≤ 65535)
    (success : encode_udp_headers packet src dst = ok out) :
    ∃ clearPacket sumOpt,
      transport_checksum clearPacket ⟨src.address, dst.address, 17#i32, 64#i32, n, total⟩ = ok sumOpt ∧
      out.val.length = clearPacket.val.length ∧
      (∀ i, i < n.val.toNat + 6 ∨ n.val.toNat + 8 ≤ i → out.val[i]? = clearPacket.val[i]?) ∧
      let sum := sumOpt.getD 0#i32
      let field := if sum = 0#i32 then 65535#i32 else sum
      ∀ i < 2, clearPacket.val[n.val.toNat + 6 + i]? = some 0#u8 ∧
        out.val[n.val.toNat + 6 + i]? = [highByte field, lowByte field][i]? ∧
        (sum = 0#i32 → out.val[n.val.toNat + 6 + i]? = some 255#u8) := by
  obtain ⟨_, _, _, _, clearPacket, sumOpt, _, _, _, _, clearWrite, computed, sumWrite⟩ :=
    finish_steps packet out src dst n total header len family bounds success
  obtain ⟨_, _, c⟩ := udpOffsets n family
  refine ⟨clearPacket, sumOpt, computed, put16_length sumWrite, ?_, ?_⟩
  · intro i outside
    exact port_outside sumWrite i (by rw [c]; omega)
  · dsimp only
    intro i hi
    rw [← c, port_at clearWrite i hi, port_at sumWrite i hi]
    have idx : i = 0 ∨ i = 1 := by omega
    rcases idx with rfl | rfl <;> exact ⟨rfl, rfl, fun h => by rw [ite_eq_left h]; rfl⟩

end NetstackProofs
