import PionLean.Refine
import Models.Crypto
import Px.Crypto
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.crypto.Fe.instPlain : Plain Pt.crypto.Fe := {}
