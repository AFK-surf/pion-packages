import PionLean.Refine
import Models.Decimal
import Px.Decimal
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.decimal.Decimal.instPlain : Plain Pt.decimal.Decimal := {}
instance Pt.decimal.DecimalError.instPlain : Plain Pt.decimal.DecimalError := {}
