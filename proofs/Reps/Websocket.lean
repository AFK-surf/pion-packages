import PionLean.Refine
import Models.Websocket
import Px.Websocket
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.websocket.Opcode.instPlain : Plain Pt.websocket.Opcode := {}
namespace Pt.websocket.Opcode
deriving instance ReflBEq, LawfulBEq for Pt.websocket.Opcode
end Pt.websocket.Opcode
