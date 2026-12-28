/- Models of functions of the package `wireguard`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Wireguard
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace wireguard

/-- Pion struct `wireguard::ReplayWindow`. -/
structure ReplayWindow where
  high : _root_.Aeneas.Std.U64
  blocks : (_root_.Pion.FixedArray _root_.Aeneas.Std.U64)

/-- Pion `wireguard::Tai64n`. -/
abbrev Tai64n := _root_.Pt.wireguard.Tai64n
@[match_pattern] abbrev Tai64n.mk := @_root_.Pt.wireguard.Tai64n.mk

/-- Pion `wireguard::Rotation`. -/
abbrev Rotation := _root_.Pt.wireguard.Rotation
@[match_pattern] abbrev Rotation.InstallInitiator := @_root_.Pt.wireguard.Rotation.InstallInitiator
@[match_pattern] abbrev Rotation.StageResponder := @_root_.Pt.wireguard.Rotation.StageResponder
@[match_pattern] abbrev Rotation.ConfirmResponder := @_root_.Pt.wireguard.Rotation.ConfirmResponder
deriving instance _root_.BEq for _root_.Pt.wireguard.Rotation
instance : _root_.Pion.Eq Rotation := { toBEq := _root_.inferInstance }

/-- Pion `wireguard::Slot`. -/
abbrev Slot := _root_.Pt.wireguard.Slot
@[match_pattern] abbrev Slot.Current := @_root_.Pt.wireguard.Slot.Current
@[match_pattern] abbrev Slot.Next := @_root_.Pt.wireguard.Slot.Next
@[match_pattern] abbrev Slot.Fresh := @_root_.Pt.wireguard.Slot.Fresh
@[match_pattern] abbrev Slot.Empty := @_root_.Pt.wireguard.Slot.Empty
deriving instance _root_.BEq for _root_.Pt.wireguard.Slot
instance : _root_.Pion.Eq Slot := { toBEq := _root_.inferInstance }

/-- `fn:wireguard::rotation_sources` -/
def rotation_sources (action : _root_.wireguard.Rotation) (has_next : _root_.Bool) :
    _root_.Aeneas.Std.Result (_root_.Option (_root_.wireguard.Slot × _root_.wireguard.Slot × _root_.wireguard.Slot)) := do
  match action with
  | .InstallInitiator =>
    let previous := (if has_next then _root_.wireguard.Slot.Next else _root_.wireguard.Slot.Current)
    _root_.Aeneas.Std.Result.ok (_root_.Option.some (_root_.wireguard.Slot.Fresh, previous, _root_.wireguard.Slot.Empty) : (_root_.Option (_root_.wireguard.Slot × _root_.wireguard.Slot × _root_.wireguard.Slot)))
  | .StageResponder =>
    _root_.Aeneas.Std.Result.ok (_root_.Option.some (_root_.wireguard.Slot.Current, _root_.wireguard.Slot.Empty, _root_.wireguard.Slot.Fresh) : (_root_.Option (_root_.wireguard.Slot × _root_.wireguard.Slot × _root_.wireguard.Slot)))
  | .ConfirmResponder =>
    _root_.Aeneas.Std.Result.ok (if has_next then (_root_.Option.some (_root_.wireguard.Slot.Next, _root_.wireguard.Slot.Current, _root_.wireguard.Slot.Empty) : (_root_.Option (_root_.wireguard.Slot × _root_.wireguard.Slot × _root_.wireguard.Slot))) else (_root_.Option.none : (_root_.Option (_root_.wireguard.Slot × _root_.wireguard.Slot × _root_.wireguard.Slot))))

/-- `fn:wireguard::session_alive` -/
def session_alive (created_ms : _root_.Aeneas.Std.I64) (now_ms : _root_.Aeneas.Std.I64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((_root_.Decidable.decide (created_ms >= 0#i64)) && (_root_.Decidable.decide (now_ms >= created_ms))) && (_root_.Decidable.decide ((_root_.Pion.I64.sub now_ms created_ms) < 180000#i64)))

/-- `fn:wireguard::ReplayWindow::new` -/
def ReplayWindow.new :
    _root_.Aeneas.Std.Result _root_.wireguard.ReplayWindow := do
  _root_.Aeneas.Std.Result.ok (_root_.wireguard.ReplayWindow.mk 0#u64 (_root_.Pion.FixedArray.make 128#i32 0#u64 : (_root_.Pion.FixedArray _root_.Aeneas.Std.U64)))

/-- `fn:wireguard::ReplayWindow::highest` -/
def ReplayWindow.highest (self : _root_.wireguard.ReplayWindow) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U64 := do
  _root_.Aeneas.Std.Result.ok self.high

/-- `fn:wireguard::reject_after_messages` -/
def reject_after_messages :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U64 := do
  _root_.Aeneas.Std.Result.ok 18446744073709543423#u64

/-- `fn:wireguard::next_send_counter` -/
def next_send_counter (counter : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.Aeneas.Std.U64) := do
  let __t ← _root_.wireguard.reject_after_messages
  _root_.Aeneas.Std.Result.ok (if counter < __t then (_root_.Option.some (_root_.Pion.U64.add counter 1#u64) : (_root_.Option _root_.Aeneas.Std.U64)) else (_root_.Option.none : (_root_.Option _root_.Aeneas.Std.U64)))

/-- `fn:wireguard::replay_slot` -/
def replay_slot (block : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (_root_.Pion.U64.to_int (_root_.Pion.U64.band block 127#u64))

/-- `fn:wireguard::replay_bit` -/
def replay_bit (counter : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.U64 := do
  let __t ← _root_.Pion.U64.shl 1#u64 (_root_.Pion.U64.band counter 63#u64)
  _root_.Aeneas.Std.Result.ok __t

/-- `fn:wireguard::ReplayWindow::can_accept` -/
def ReplayWindow.can_accept (self : _root_.wireguard.ReplayWindow) (counter : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.wireguard.reject_after_messages
  if counter >= __t then
    _root_.Aeneas.Std.Result.ok _root_.Bool.false
  else
    if counter > self.high then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      if (_root_.Pion.U64.sub self.high counter) <= 8128#u64 then
        let __t_1 ← _root_.Pion.U64.shr counter 6#u64
        let __t_2 ← _root_.wireguard.replay_slot __t_1
        let __t_3 ← _root_.Pion.FixedArray.get self.blocks __t_2
        let __t_4 ← _root_.wireguard.replay_bit counter
        _root_.Aeneas.Std.Result.ok ((_root_.Pion.U64.band __t_3 __t_4) == 0#u64)
      else
        _root_.Aeneas.Std.Result.ok _root_.Bool.false

def ReplayWindow.accept_loop0.body (__t_3 : _root_.Aeneas.Std.I32) (previous : _root_.Aeneas.Std.U64) (i : _root_.Aeneas.Std.I32) (self : _root_.wireguard.ReplayWindow) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.ControlFlow (_root_.Aeneas.Std.I32 × _root_.wireguard.ReplayWindow) (_root_.Aeneas.Std.I32 × _root_.wireguard.ReplayWindow)) := do
  if i < __t_3 then
    let __t_4 ← _root_.wireguard.replay_slot (_root_.Pion.U64.add (_root_.Pion.U64.add previous 1#u64) (_root_.Pion.I64.to_uint64 (_root_.Pion.I32.to_int64 i)))
    let __t_5 := __t_4
    let __t_6 ← _root_.Pion.FixedArray.set self.blocks __t_5 0#u64
    let self1 := { self with blocks := __t_6 }
    let i1 := (_root_.Pion.I32.add i 1#i32)
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.cont (i1, self1))
  else
    _root_.Aeneas.Std.Result.ok (_root_.Aeneas.Std.ControlFlow.done (i, self))

def ReplayWindow.accept_loop0 (__t_3 : _root_.Aeneas.Std.I32) (previous : _root_.Aeneas.Std.U64) (i : _root_.Aeneas.Std.I32) (self : _root_.wireguard.ReplayWindow) :
    _root_.Aeneas.Std.Result (_root_.Aeneas.Std.I32 × _root_.wireguard.ReplayWindow) :=
  _root_.Aeneas.Std.loop (fun (i, self) => _root_.wireguard.ReplayWindow.accept_loop0.body __t_3 previous i self) (i, self)

/-- `fn:wireguard::ReplayWindow::accept` -/
def ReplayWindow.accept (self : _root_.wireguard.ReplayWindow) (counter : _root_.Aeneas.Std.U64) :
    _root_.Aeneas.Std.Result (_root_.Bool × _root_.wireguard.ReplayWindow) := do
  let __t ← _root_.wireguard.ReplayWindow.can_accept self counter
  if (!__t) then
    _root_.Aeneas.Std.Result.ok (_root_.Bool.false, self)
  else
    let block ← _root_.Pion.U64.shr counter 6#u64
    let self1 ← do
      if counter > self.high then
        let previous ← _root_.Pion.U64.shr self.high 6#u64
        let span := (_root_.Pion.U64.sub block previous)
        let clear := (if span >= 128#u64 then 128#i32 else (_root_.Pion.U64.to_int span))
        let __t_3 := clear
        let i := 0#i32
        let (i1, self2) ← _root_.wireguard.ReplayWindow.accept_loop0 __t_3 previous i self
        let self3 := { self2 with high := counter }
        _root_.Aeneas.Std.Result.ok self3
      else
        _root_.Aeneas.Std.Result.ok self
    let slot ← _root_.wireguard.replay_slot block
    let __t_8 := slot
    let __t_9 ← _root_.Pion.FixedArray.get self1.blocks slot
    let __t_10 ← _root_.wireguard.replay_bit counter
    let __t_11 ← _root_.Pion.FixedArray.set self1.blocks __t_8 (_root_.Pion.U64.bor __t_9 __t_10)
    let self4 := { self1 with blocks := __t_11 }
    _root_.Aeneas.Std.Result.ok (_root_.Bool.true, self4)

/-- `fn:wireguard::Tai64n::new` -/
def Tai64n.new (seconds : _root_.Aeneas.Std.U64) (nanos : _root_.Aeneas.Std.U32) :
    _root_.Aeneas.Std.Result (_root_.Option _root_.wireguard.Tai64n) := do
  _root_.Aeneas.Std.Result.ok (if nanos < 1000000000#u32 then (_root_.Option.some (_root_.wireguard.Tai64n.mk seconds nanos) : (_root_.Option _root_.wireguard.Tai64n)) else (_root_.Option.none : (_root_.Option _root_.wireguard.Tai64n)))

/-- `fn:wireguard::Tai64n::newer_than` -/
def Tai64n.newer_than (self : _root_.wireguard.Tai64n) (older : _root_.wireguard.Tai64n) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (self.seconds > older.seconds)) || ((self.seconds == older.seconds) && (_root_.Decidable.decide (self.nanos > older.nanos))))

end wireguard
