import PionLean.Refine
import Models.Noise
import Px.Noise
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.noise.HandshakeStep.instPlain : Plain Pt.noise.HandshakeStep := {}
namespace Pt.noise.HandshakeStep
deriving instance ReflBEq, LawfulBEq for Pt.noise.HandshakeStep
end Pt.noise.HandshakeStep
instance Pt.noise.HandshakeAction.instPlain : Plain Pt.noise.HandshakeAction := {}
namespace Pt.noise.HandshakeAction
deriving instance ReflBEq, LawfulBEq for Pt.noise.HandshakeAction
end Pt.noise.HandshakeAction
