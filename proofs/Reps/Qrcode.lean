import PionLean.Refine
import Models.Qrcode
import Px.Qrcode
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.qrcode.Mode.instPlain : Plain Pt.qrcode.Mode := {}
namespace Pt.qrcode.Mode
deriving instance ReflBEq, LawfulBEq for Pt.qrcode.Mode
end Pt.qrcode.Mode
