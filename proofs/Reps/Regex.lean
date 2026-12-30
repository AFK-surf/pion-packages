import PionLean.Refine
import Models.Regex
import Px.Regex
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.regex.CharRange.instPlain : Plain Pt.regex.CharRange := {}
instance Pt.regex.LookKind.instPlain : Plain Pt.regex.LookKind := {}
namespace Pt.regex.LookKind
deriving instance ReflBEq, LawfulBEq for Pt.regex.LookKind
end Pt.regex.LookKind
