import PionLean.Refine
import Models.Crdt
import Px.Crdt
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.crdt.Id.instPlain : Plain Pt.crdt.Id := {}
instance Pt.crdt.DeleteItem.instPlain : Plain Pt.crdt.DeleteItem := {}
