import PionLean.Refine
import Models.Jwt
import Px.Jwt
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.jwt.Algorithm.instPlain : Plain Pt.jwt.Algorithm := {}
namespace Pt.jwt.Algorithm
deriving instance ReflBEq, LawfulBEq for Pt.jwt.Algorithm
end Pt.jwt.Algorithm

instance Pt.jwt.JwtError.instRep : Rep _root_.jwt.JwtError Pt.jwt.JwtError where
  rel H F x y := match x, y with
    | .InvalidTokenFormat x0, .InvalidTokenFormat y0 => Rep.rel H F x0 y0
    | .TokenTooLarge x0 x1, .TokenTooLarge y0 y1 => x0 = y0 ∧ x1 = y1
    | .InvalidBase64Url x0, .InvalidBase64Url y0 => Rep.rel H F x0 y0
    | .InvalidUtf8 x0, .InvalidUtf8 y0 => Rep.rel H F x0 y0
    | .InvalidJson x0, .InvalidJson y0 => Rep.rel H F x0 y0
    | .DuplicateJsonKey x0, .DuplicateJsonKey y0 => Rep.rel H F x0 y0
    | .JsonDepthExceeded x0, .JsonDepthExceeded y0 => x0 = y0
    | .InvalidHeader x0, .InvalidHeader y0 => Rep.rel H F x0 y0
    | .InvalidClaims x0, .InvalidClaims y0 => Rep.rel H F x0 y0
    | .AlgorithmNoneNotAllowed, .AlgorithmNoneNotAllowed => True
    | .UnsupportedAlgorithm x0, .UnsupportedAlgorithm y0 => Rep.rel H F x0 y0
    | .AlgorithmMismatch x0, .AlgorithmMismatch y0 => Rep.rel H F x0 y0
    | .EmptyAllowedAlgorithms, .EmptyAllowedAlgorithms => True
    | .UnsupportedCriticalHeader x0, .UnsupportedCriticalHeader y0 => Rep.rel H F x0 y0
    | .InvalidSignature, .InvalidSignature => True
    | .ExpiredSignature, .ExpiredSignature => True
    | .ImmatureSignature, .ImmatureSignature => True
    | .InvalidIssuer, .InvalidIssuer => True
    | .InvalidAudience, .InvalidAudience => True
    | .InvalidSubject, .InvalidSubject => True
    | .MissingRequiredClaim x0, .MissingRequiredClaim y0 => Rep.rel H F x0 y0
    | .InvalidKey x0, .InvalidKey y0 => Rep.rel H F x0 y0
    | .InvalidJwk x0, .InvalidJwk y0 => Rep.rel H F x0 y0
    | _, _ => False
  mono h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun h0 => Rep.mono h h0
      | exact fun ⟨h0, h1⟩ => ⟨h0, h1⟩
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun _ => trivial
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun _ => trivial
      | exact fun h0 => Rep.mono h h0
      | exact fun _ => trivial
      | exact fun _ => trivial
      | exact fun _ => trivial
      | exact fun _ => trivial
      | exact fun _ => trivial
      | exact fun _ => trivial
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h0 => Rep.mono h h0
      | exact fun h => h.elim
  frame h := by
    rename_i x y; cases x <;> cases y
    all_goals first
      | exact fun h0 => Rep.frame h h0
      | exact fun ⟨h0, h1⟩ => ⟨h0, h1⟩
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun _ => trivial
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun _ => trivial
      | exact fun h0 => Rep.frame h h0
      | exact fun _ => trivial
      | exact fun _ => trivial
      | exact fun _ => trivial
      | exact fun _ => trivial
      | exact fun _ => trivial
      | exact fun _ => trivial
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h0 => Rep.frame h h0
      | exact fun h => h.elim
instance Pt.jwt.JwtError.instNoLocs : NoLocs _root_.jwt.JwtError := ⟨by
  intro H F x y; cases x <;> cases y
  all_goals first
      | (rename_i a b; exact NoLocs.nl (H := H) (F := F) (x := a) (y := b))
      | exact fun h0 => NoLocs.nl h0
      | exact fun ⟨h0, h1⟩ => ⟨h0, h1⟩
      | exact fun h0 => NoLocs.nl h0
      | exact fun h0 => NoLocs.nl h0
      | exact fun h0 => NoLocs.nl h0
      | exact fun h0 => NoLocs.nl h0
      | exact fun h0 => h0
      | exact fun h0 => NoLocs.nl h0
      | exact fun h0 => NoLocs.nl h0
      | exact fun _ => trivial
      | exact fun h0 => NoLocs.nl h0
      | exact fun h0 => NoLocs.nl h0
      | exact fun _ => trivial
      | exact fun h0 => NoLocs.nl h0
      | exact fun _ => trivial
      | exact fun _ => trivial
      | exact fun _ => trivial
      | exact fun _ => trivial
      | exact fun _ => trivial
      | exact fun _ => trivial
      | exact fun h0 => NoLocs.nl h0
      | exact fun h0 => NoLocs.nl h0
      | exact fun h0 => NoLocs.nl h0
      | exact fun h => h.elim⟩
theorem Pt.jwt.JwtError.InvalidTokenFormat.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.jwt.JwtError.InvalidTokenFormat x0) (Pt.jwt.JwtError.InvalidTokenFormat y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.jwt.JwtError.InvalidTokenFormat.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.jwt.JwtError.InvalidTokenFormat x0) (Pt.jwt.JwtError.InvalidTokenFormat y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_jwt_JwtError_InvalidTokenFormat" : tactic => `(tactic| exact Pt.jwt.JwtError.InvalidTokenFormat.make (by prep))
theorem Pt.jwt.JwtError.TokenTooLarge.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.I32} {y0 : _} {x1 : Aeneas.Std.I32} {y1 : _} (h : H.rep F (_root_.jwt.JwtError.TokenTooLarge x0 x1) (Pt.jwt.JwtError.TokenTooLarge y0 y1)) : x0 = y0 ∧ x1 = y1 := by
  have ⟨h0, h1⟩ := h.rel
  exact ⟨h0, h1⟩
theorem Pt.jwt.JwtError.TokenTooLarge.make {H : Heap}  {x0 : Aeneas.Std.I32} {y0 : _} {x1 : Aeneas.Std.I32} {y1 : _} (h0 : x0 = y0) (h1 : x1 = y1) : H.rep .none (_root_.jwt.JwtError.TokenTooLarge x0 x1) (Pt.jwt.JwtError.TokenTooLarge y0 y1) := by
  refine ⟨⟨h0, h1⟩, ?_⟩
  exact fun _ h => h.elim
macro "pclose_jwt_JwtError_TokenTooLarge" : tactic => `(tactic| exact Pt.jwt.JwtError.TokenTooLarge.make (by peq) (by peq))
theorem Pt.jwt.JwtError.InvalidBase64Url.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.jwt.JwtError.InvalidBase64Url x0) (Pt.jwt.JwtError.InvalidBase64Url y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.jwt.JwtError.InvalidBase64Url.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.jwt.JwtError.InvalidBase64Url x0) (Pt.jwt.JwtError.InvalidBase64Url y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_jwt_JwtError_InvalidBase64Url" : tactic => `(tactic| exact Pt.jwt.JwtError.InvalidBase64Url.make (by prep))
theorem Pt.jwt.JwtError.InvalidUtf8.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.jwt.JwtError.InvalidUtf8 x0) (Pt.jwt.JwtError.InvalidUtf8 y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.jwt.JwtError.InvalidUtf8.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.jwt.JwtError.InvalidUtf8 x0) (Pt.jwt.JwtError.InvalidUtf8 y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_jwt_JwtError_InvalidUtf8" : tactic => `(tactic| exact Pt.jwt.JwtError.InvalidUtf8.make (by prep))
theorem Pt.jwt.JwtError.InvalidJson.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.jwt.JwtError.InvalidJson x0) (Pt.jwt.JwtError.InvalidJson y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.jwt.JwtError.InvalidJson.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.jwt.JwtError.InvalidJson x0) (Pt.jwt.JwtError.InvalidJson y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_jwt_JwtError_InvalidJson" : tactic => `(tactic| exact Pt.jwt.JwtError.InvalidJson.make (by prep))
theorem Pt.jwt.JwtError.DuplicateJsonKey.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.jwt.JwtError.DuplicateJsonKey x0) (Pt.jwt.JwtError.DuplicateJsonKey y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.jwt.JwtError.DuplicateJsonKey.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.jwt.JwtError.DuplicateJsonKey x0) (Pt.jwt.JwtError.DuplicateJsonKey y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_jwt_JwtError_DuplicateJsonKey" : tactic => `(tactic| exact Pt.jwt.JwtError.DuplicateJsonKey.make (by prep))
theorem Pt.jwt.JwtError.JsonDepthExceeded.inv {H : Heap} {F : Locs} {x0 : Aeneas.Std.I32} {y0 : _} (h : H.rep F (_root_.jwt.JwtError.JsonDepthExceeded x0) (Pt.jwt.JwtError.JsonDepthExceeded y0)) : x0 = y0 := by
  have h0 := h.rel
  exact h0
theorem Pt.jwt.JwtError.JsonDepthExceeded.make {H : Heap}  {x0 : Aeneas.Std.I32} {y0 : _} (h0 : x0 = y0) : H.rep .none (_root_.jwt.JwtError.JsonDepthExceeded x0) (Pt.jwt.JwtError.JsonDepthExceeded y0) := by
  refine ⟨h0, ?_⟩
  exact fun _ h => h.elim
macro "pclose_jwt_JwtError_JsonDepthExceeded" : tactic => `(tactic| exact Pt.jwt.JwtError.JsonDepthExceeded.make (by peq))
theorem Pt.jwt.JwtError.InvalidHeader.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.jwt.JwtError.InvalidHeader x0) (Pt.jwt.JwtError.InvalidHeader y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.jwt.JwtError.InvalidHeader.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.jwt.JwtError.InvalidHeader x0) (Pt.jwt.JwtError.InvalidHeader y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_jwt_JwtError_InvalidHeader" : tactic => `(tactic| exact Pt.jwt.JwtError.InvalidHeader.make (by prep))
theorem Pt.jwt.JwtError.InvalidClaims.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.jwt.JwtError.InvalidClaims x0) (Pt.jwt.JwtError.InvalidClaims y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.jwt.JwtError.InvalidClaims.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.jwt.JwtError.InvalidClaims x0) (Pt.jwt.JwtError.InvalidClaims y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_jwt_JwtError_InvalidClaims" : tactic => `(tactic| exact Pt.jwt.JwtError.InvalidClaims.make (by prep))
theorem Pt.jwt.JwtError.AlgorithmNoneNotAllowed.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.jwt.JwtError.AlgorithmNoneNotAllowed ) (Pt.jwt.JwtError.AlgorithmNoneNotAllowed )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.jwt.JwtError.AlgorithmNoneNotAllowed.make {H : Heap}    : H.rep .none (_root_.jwt.JwtError.AlgorithmNoneNotAllowed ) (Pt.jwt.JwtError.AlgorithmNoneNotAllowed ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_jwt_JwtError_AlgorithmNoneNotAllowed" : tactic => `(tactic| exact Pt.jwt.JwtError.AlgorithmNoneNotAllowed.make)
theorem Pt.jwt.JwtError.UnsupportedAlgorithm.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.jwt.JwtError.UnsupportedAlgorithm x0) (Pt.jwt.JwtError.UnsupportedAlgorithm y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.jwt.JwtError.UnsupportedAlgorithm.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.jwt.JwtError.UnsupportedAlgorithm x0) (Pt.jwt.JwtError.UnsupportedAlgorithm y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_jwt_JwtError_UnsupportedAlgorithm" : tactic => `(tactic| exact Pt.jwt.JwtError.UnsupportedAlgorithm.make (by prep))
theorem Pt.jwt.JwtError.AlgorithmMismatch.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.jwt.JwtError.AlgorithmMismatch x0) (Pt.jwt.JwtError.AlgorithmMismatch y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.jwt.JwtError.AlgorithmMismatch.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.jwt.JwtError.AlgorithmMismatch x0) (Pt.jwt.JwtError.AlgorithmMismatch y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_jwt_JwtError_AlgorithmMismatch" : tactic => `(tactic| exact Pt.jwt.JwtError.AlgorithmMismatch.make (by prep))
theorem Pt.jwt.JwtError.EmptyAllowedAlgorithms.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.jwt.JwtError.EmptyAllowedAlgorithms ) (Pt.jwt.JwtError.EmptyAllowedAlgorithms )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.jwt.JwtError.EmptyAllowedAlgorithms.make {H : Heap}    : H.rep .none (_root_.jwt.JwtError.EmptyAllowedAlgorithms ) (Pt.jwt.JwtError.EmptyAllowedAlgorithms ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_jwt_JwtError_EmptyAllowedAlgorithms" : tactic => `(tactic| exact Pt.jwt.JwtError.EmptyAllowedAlgorithms.make)
theorem Pt.jwt.JwtError.UnsupportedCriticalHeader.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.jwt.JwtError.UnsupportedCriticalHeader x0) (Pt.jwt.JwtError.UnsupportedCriticalHeader y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.jwt.JwtError.UnsupportedCriticalHeader.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.jwt.JwtError.UnsupportedCriticalHeader x0) (Pt.jwt.JwtError.UnsupportedCriticalHeader y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_jwt_JwtError_UnsupportedCriticalHeader" : tactic => `(tactic| exact Pt.jwt.JwtError.UnsupportedCriticalHeader.make (by prep))
theorem Pt.jwt.JwtError.InvalidSignature.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.jwt.JwtError.InvalidSignature ) (Pt.jwt.JwtError.InvalidSignature )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.jwt.JwtError.InvalidSignature.make {H : Heap}    : H.rep .none (_root_.jwt.JwtError.InvalidSignature ) (Pt.jwt.JwtError.InvalidSignature ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_jwt_JwtError_InvalidSignature" : tactic => `(tactic| exact Pt.jwt.JwtError.InvalidSignature.make)
theorem Pt.jwt.JwtError.ExpiredSignature.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.jwt.JwtError.ExpiredSignature ) (Pt.jwt.JwtError.ExpiredSignature )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.jwt.JwtError.ExpiredSignature.make {H : Heap}    : H.rep .none (_root_.jwt.JwtError.ExpiredSignature ) (Pt.jwt.JwtError.ExpiredSignature ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_jwt_JwtError_ExpiredSignature" : tactic => `(tactic| exact Pt.jwt.JwtError.ExpiredSignature.make)
theorem Pt.jwt.JwtError.ImmatureSignature.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.jwt.JwtError.ImmatureSignature ) (Pt.jwt.JwtError.ImmatureSignature )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.jwt.JwtError.ImmatureSignature.make {H : Heap}    : H.rep .none (_root_.jwt.JwtError.ImmatureSignature ) (Pt.jwt.JwtError.ImmatureSignature ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_jwt_JwtError_ImmatureSignature" : tactic => `(tactic| exact Pt.jwt.JwtError.ImmatureSignature.make)
theorem Pt.jwt.JwtError.InvalidIssuer.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.jwt.JwtError.InvalidIssuer ) (Pt.jwt.JwtError.InvalidIssuer )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.jwt.JwtError.InvalidIssuer.make {H : Heap}    : H.rep .none (_root_.jwt.JwtError.InvalidIssuer ) (Pt.jwt.JwtError.InvalidIssuer ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_jwt_JwtError_InvalidIssuer" : tactic => `(tactic| exact Pt.jwt.JwtError.InvalidIssuer.make)
theorem Pt.jwt.JwtError.InvalidAudience.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.jwt.JwtError.InvalidAudience ) (Pt.jwt.JwtError.InvalidAudience )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.jwt.JwtError.InvalidAudience.make {H : Heap}    : H.rep .none (_root_.jwt.JwtError.InvalidAudience ) (Pt.jwt.JwtError.InvalidAudience ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_jwt_JwtError_InvalidAudience" : tactic => `(tactic| exact Pt.jwt.JwtError.InvalidAudience.make)
theorem Pt.jwt.JwtError.InvalidSubject.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.jwt.JwtError.InvalidSubject ) (Pt.jwt.JwtError.InvalidSubject )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.jwt.JwtError.InvalidSubject.make {H : Heap}    : H.rep .none (_root_.jwt.JwtError.InvalidSubject ) (Pt.jwt.JwtError.InvalidSubject ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_jwt_JwtError_InvalidSubject" : tactic => `(tactic| exact Pt.jwt.JwtError.InvalidSubject.make)
theorem Pt.jwt.JwtError.MissingRequiredClaim.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.jwt.JwtError.MissingRequiredClaim x0) (Pt.jwt.JwtError.MissingRequiredClaim y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.jwt.JwtError.MissingRequiredClaim.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.jwt.JwtError.MissingRequiredClaim x0) (Pt.jwt.JwtError.MissingRequiredClaim y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_jwt_JwtError_MissingRequiredClaim" : tactic => `(tactic| exact Pt.jwt.JwtError.MissingRequiredClaim.make (by prep))
theorem Pt.jwt.JwtError.InvalidKey.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.jwt.JwtError.InvalidKey x0) (Pt.jwt.JwtError.InvalidKey y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.jwt.JwtError.InvalidKey.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.jwt.JwtError.InvalidKey x0) (Pt.jwt.JwtError.InvalidKey y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_jwt_JwtError_InvalidKey" : tactic => `(tactic| exact Pt.jwt.JwtError.InvalidKey.make (by prep))
theorem Pt.jwt.JwtError.InvalidJwk.inv {H : Heap} {F : Locs} {x0 : String} {y0 : _} (h : H.rep F (_root_.jwt.JwtError.InvalidJwk x0) (Pt.jwt.JwtError.InvalidJwk y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.jwt.JwtError.InvalidJwk.make {H : Heap} {F0 : Locs} {x0 : String} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.jwt.JwtError.InvalidJwk x0) (Pt.jwt.JwtError.InvalidJwk y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_jwt_JwtError_InvalidJwk" : tactic => `(tactic| exact Pt.jwt.JwtError.InvalidJwk.make (by prep))
