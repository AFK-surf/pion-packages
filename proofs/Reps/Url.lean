import PionLean.Refine
import Models.Url
import Px.Url
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.url.Ipv4Addr.instPlain : Plain Pt.url.Ipv4Addr := {}
instance Pt.url.Ipv6Addr.instPlain : Plain Pt.url.Ipv6Addr := {}
