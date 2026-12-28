/- Models of functions of the package `noise`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Noise
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace noise

/-- Pion `noise::HandshakeStep`. -/
abbrev HandshakeStep := _root_.Pt.noise.HandshakeStep
@[match_pattern] abbrev HandshakeStep.WriteInitiation := @_root_.Pt.noise.HandshakeStep.WriteInitiation
@[match_pattern] abbrev HandshakeStep.ReadInitiation := @_root_.Pt.noise.HandshakeStep.ReadInitiation
@[match_pattern] abbrev HandshakeStep.WriteResponse := @_root_.Pt.noise.HandshakeStep.WriteResponse
@[match_pattern] abbrev HandshakeStep.ReadResponse := @_root_.Pt.noise.HandshakeStep.ReadResponse
@[match_pattern] abbrev HandshakeStep.Complete := @_root_.Pt.noise.HandshakeStep.Complete
@[match_pattern] abbrev HandshakeStep.Split := @_root_.Pt.noise.HandshakeStep.Split
deriving instance _root_.BEq for _root_.Pt.noise.HandshakeStep
instance : _root_.Pion.Eq HandshakeStep := { toBEq := _root_.inferInstance }

/-- Pion `noise::HandshakeAction`. -/
abbrev HandshakeAction := _root_.Pt.noise.HandshakeAction
@[match_pattern] abbrev HandshakeAction.Write := @_root_.Pt.noise.HandshakeAction.Write
@[match_pattern] abbrev HandshakeAction.Read := @_root_.Pt.noise.HandshakeAction.Read
@[match_pattern] abbrev HandshakeAction.Split := @_root_.Pt.noise.HandshakeAction.Split
deriving instance _root_.BEq for _root_.Pt.noise.HandshakeAction
instance : _root_.Pion.Eq HandshakeAction := { toBEq := _root_.inferInstance }

/-- `fn:noise::advance_handshake` -/
def advance_handshake (step : _root_.noise.HandshakeStep) (action : _root_.noise.HandshakeAction) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.noise.HandshakeStep) := do
  let __t := (step, action)
  match __t with
  | (.WriteInitiation, .Write) =>
    _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.noise.HandshakeStep.ReadResponse : (_root_.Option _root_.noise.HandshakeStep))
  | (.ReadInitiation, .Read) =>
    _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.noise.HandshakeStep.WriteResponse : (_root_.Option _root_.noise.HandshakeStep))
  | (.WriteResponse, .Write) =>
    _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.noise.HandshakeStep.Complete : (_root_.Option _root_.noise.HandshakeStep))
  | (.ReadResponse, .Read) =>
    _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.noise.HandshakeStep.Complete : (_root_.Option _root_.noise.HandshakeStep))
  | (.Complete, .Split) =>
    _root_.Aeneas.Std.Result.ok (_root_.Option.some _root_.noise.HandshakeStep.Split : (_root_.Option _root_.noise.HandshakeStep))
  | _ =>
    _root_.Aeneas.Std.Result.ok (_root_.Option.none : (_root_.Option _root_.noise.HandshakeStep))

/-- `fn:noise::CipherState::next_nonce` -/
def CipherState.next_nonce (nonce : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.Aeneas.Std.U64) := do
  _root_.Aeneas.Std.Result.ok (if nonce = 18446744073709551615#u64 then (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.U64)) else (_root_.Option.some (_root_.Pion.U64.add nonce 1#u64) : (_root_.Option _root_.Aeneas.Std.U64)))

end noise
