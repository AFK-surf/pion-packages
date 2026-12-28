import PionLean.Refine
import Models.Asn1
import Px.Asn1
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.asn1.TagClass.instPlain : Plain Pt.asn1.TagClass := {}
namespace Pt.asn1.TagClass
deriving instance ReflBEq, LawfulBEq for Pt.asn1.TagClass
end Pt.asn1.TagClass
