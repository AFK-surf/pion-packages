import PionLean.Refine
import Models.Tls13
import Px.Tls13
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.tls13.EchLayout.instPlain : Plain Pt.tls13.EchLayout := {}
instance Pt.tls13.EchStatus.instPlain : Plain Pt.tls13.EchStatus := {}
namespace Pt.tls13.EchStatus
deriving instance ReflBEq, LawfulBEq for Pt.tls13.EchStatus
end Pt.tls13.EchStatus
instance Pt.tls13.EchOutcome.instPlain : Plain Pt.tls13.EchOutcome := {}
namespace Pt.tls13.EchOutcome
deriving instance ReflBEq, LawfulBEq for Pt.tls13.EchOutcome
end Pt.tls13.EchOutcome
