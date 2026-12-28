import PionLean.Refine
import Models.Mqtt
import Px.Mqtt
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.mqtt.QoS.instPlain : Plain Pt.mqtt.QoS := {}
namespace Pt.mqtt.QoS
deriving instance ReflBEq, LawfulBEq for Pt.mqtt.QoS
end Pt.mqtt.QoS
instance Pt.mqtt.PacketType.instPlain : Plain Pt.mqtt.PacketType := {}
namespace Pt.mqtt.PacketType
deriving instance ReflBEq, LawfulBEq for Pt.mqtt.PacketType
end Pt.mqtt.PacketType
