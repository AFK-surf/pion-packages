import PionLean.Refine
import Models.Netaddr
import Px.Netaddr
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.netaddr.Ipv4Addr.instPlain : Plain Pt.netaddr.Ipv4Addr := {}
instance Pt.netaddr.Ipv6Addr.instPlain : Plain Pt.netaddr.Ipv6Addr := {}
instance Pt.netaddr.IpAddr.instPlain : Plain Pt.netaddr.IpAddr := {}
instance Pt.netaddr.IpPrefix.instPlain : Plain Pt.netaddr.IpPrefix := {}
instance Pt.netaddr.SocketAddr.instPlain : Plain Pt.netaddr.SocketAddr := {}
