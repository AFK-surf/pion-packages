import PionLean.Refine
import Models.Http2
import Px.Http2
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.http2.StreamState.instPlain : Plain Pt.http2.StreamState := {}
namespace Pt.http2.StreamState
deriving instance ReflBEq, LawfulBEq for Pt.http2.StreamState
end Pt.http2.StreamState
