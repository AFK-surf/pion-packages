import Reps.Noise
set_option maxHeartbeats 4000000
set_option maxRecDepth 4000
set_option linter.all false
open PionLean.Sem Aeneas.Std
namespace Ref
variable {Γ : Ctx}
theorem _root_.Px.noise.advance_handshake.ref {H : Heap} {x0 : _root_.noise.HandshakeStep} {x1 : _root_.noise.HandshakeAction}   :
    Refines Γ H (_root_.noise.advance_handshake x0 x1) (Px.noise.advance_handshake x0 x1) (Ok .none .none H) := by
  unfold _root_.noise.advance_handshake Px.noise.advance_handshake; prefine
theorem _root_.Px.noise.CipherState.next_nonce.ref {H : Heap} {x0 : Aeneas.Std.U64}   :
    Refines Γ H (_root_.noise.CipherState.next_nonce x0) (Px.noise.CipherState.next_nonce x0) (Ok .none .none H) := by
  unfold _root_.noise.CipherState.next_nonce Px.noise.CipherState.next_nonce; prefine
end Ref
