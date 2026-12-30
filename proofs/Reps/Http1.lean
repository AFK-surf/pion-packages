import PionLean.Refine
import Models.Http1
import Px.Http1
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.http1.Version.instPlain : Plain Pt.http1.Version := {}
namespace Pt.http1.Version
deriving instance ReflBEq, LawfulBEq for Pt.http1.Version
end Pt.http1.Version
instance Pt.http1.Framing.instPlain : Plain Pt.http1.Framing := {}
