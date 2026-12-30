import PionLean.Refine
import Models.Bson
import Px.Bson
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.bson.BinarySubtype.instPlain : Plain Pt.bson.BinarySubtype := {}
