import PionLean.Refine
import Models.Protobuf
import Px.Protobuf
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.protobuf.WireType.instPlain : Plain Pt.protobuf.WireType := {}
namespace Pt.protobuf.WireType
deriving instance ReflBEq, LawfulBEq for Pt.protobuf.WireType
end Pt.protobuf.WireType
