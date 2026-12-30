import PionLean.Refine
import Models.Wasm
import Px.Wasm
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.wasm.Limits.instPlain : Plain Pt.wasm.Limits := {}
instance Pt.wasm.ValType.instPlain : Plain Pt.wasm.ValType := {}
namespace Pt.wasm.ValType
deriving instance ReflBEq, LawfulBEq for Pt.wasm.ValType
end Pt.wasm.ValType
