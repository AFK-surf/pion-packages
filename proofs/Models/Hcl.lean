/- Models of functions of the package `hcl`, kept by hand. -/
import Aeneas
import PionLean
import Pt.Hcl
open Aeneas Aeneas.Std Result ControlFlow Error Pion
set_option linter.dupNamespace false
set_option linter.unusedVariables false
set_option maxHeartbeats 1000000
set_option maxRecDepth 2048

namespace hcl

/-- `fn:hcl::is_hcl_ident_start` -/
def is_hcl_ident_start (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok (((((_root_.Decidable.decide (b >= 65#i32)) && (_root_.Decidable.decide (b <= 90#i32))) || ((_root_.Decidable.decide (b >= 97#i32)) && (_root_.Decidable.decide (b <= 122#i32)))) || (b == 95#i32)) || (_root_.Decidable.decide (b >= 128#i32)))

/-- `fn:hcl::is_hcl_ident_cont` -/
def is_hcl_ident_cont (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  let __t ← _root_.hcl.is_hcl_ident_start b
  _root_.Aeneas.Std.Result.ok ((__t || ((_root_.Decidable.decide (b >= 48#i32)) && (_root_.Decidable.decide (b <= 57#i32)))) || (b == 45#i32))

/-- `fn:hcl::is_hcl_digit` -/
def is_hcl_digit (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (b >= 48#i32)) && (_root_.Decidable.decide (b <= 57#i32)))

/-- `fn:hcl::hcl_hex_val` -/
def hcl_hex_val (b : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if ((_root_.Decidable.decide (b >= 48#i32)) && (_root_.Decidable.decide (b <= 57#i32))) then (_root_.Pion.I32.sub b 48#i32) else (if ((_root_.Decidable.decide (b >= 65#i32)) && (_root_.Decidable.decide (b <= 70#i32))) then (_root_.Pion.I32.sub b 55#i32) else (if ((_root_.Decidable.decide (b >= 97#i32)) && (_root_.Decidable.decide (b <= 102#i32))) then (_root_.Pion.I32.sub b 87#i32) else (-1)#i32)))

/-- `fn:hcl::hcl_effective_max_depth` -/
def hcl_effective_max_depth (max_depth : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  _root_.Aeneas.Std.Result.ok (if max_depth < 1#i32 then 1#i32 else (if max_depth > 160#i32 then 160#i32 else max_depth))

/-- `fn:hcl::is_unicode_space` -/
def is_unicode_space (cp : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Bool := do
  if cp <= 32#i32 then
    _root_.Aeneas.Std.Result.ok ((((((cp == 32#i32) || (cp == 9#i32)) || (cp == 10#i32)) || (cp == 11#i32)) || (cp == 12#i32)) || (cp == 13#i32))
  else
    if ((((((((cp == 133#i32) || (cp == 160#i32)) || (cp == 5760#i32)) || (cp == 8232#i32)) || (cp == 8233#i32)) || (cp == 8239#i32)) || (cp == 8287#i32)) || (cp == 12288#i32)) then
      _root_.Aeneas.Std.Result.ok _root_.Bool.true
    else
      _root_.Aeneas.Std.Result.ok ((_root_.Decidable.decide (cp >= 8192#i32)) && (_root_.Decidable.decide (cp <= 8202#i32)))

/-- `fn:hcl::unicode_cp_to_lower` -/
def unicode_cp_to_lower (cp : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if ((_root_.Decidable.decide (cp >= 65#i32)) && (_root_.Decidable.decide (cp <= 90#i32))) then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add cp 32#i32)
  else
    if cp < 128#i32 then
      _root_.Aeneas.Std.Result.ok cp
    else
      if (((_root_.Decidable.decide (cp >= 192#i32)) && (_root_.Decidable.decide (cp <= 214#i32))) || ((_root_.Decidable.decide (cp >= 216#i32)) && (_root_.Decidable.decide (cp <= 222#i32)))) then
        _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add cp 32#i32)
      else
        if cp = 304#i32 then
          _root_.Aeneas.Std.Result.ok 105#i32
        else
          if cp = 376#i32 then
            _root_.Aeneas.Std.Result.ok 255#i32
          else
            if (((((((_root_.Decidable.decide (cp >= 256#i32)) && (_root_.Decidable.decide (cp <= 302#i32))) && ((_root_.Pion.I32.band cp 1#i32) == 0#i32)) || (((_root_.Decidable.decide (cp >= 306#i32)) && (_root_.Decidable.decide (cp <= 310#i32))) && ((_root_.Pion.I32.band cp 1#i32) == 0#i32))) || (((_root_.Decidable.decide (cp >= 313#i32)) && (_root_.Decidable.decide (cp <= 327#i32))) && ((_root_.Pion.I32.band cp 1#i32) == 1#i32))) || (((_root_.Decidable.decide (cp >= 330#i32)) && (_root_.Decidable.decide (cp <= 374#i32))) && ((_root_.Pion.I32.band cp 1#i32) == 0#i32))) || (((_root_.Decidable.decide (cp >= 377#i32)) && (_root_.Decidable.decide (cp <= 381#i32))) && ((_root_.Pion.I32.band cp 1#i32) == 1#i32))) then
              _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add cp 1#i32)
            else
              if (((_root_.Decidable.decide (cp >= 913#i32)) && (_root_.Decidable.decide (cp <= 929#i32))) || ((_root_.Decidable.decide (cp >= 931#i32)) && (_root_.Decidable.decide (cp <= 939#i32)))) then
                _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add cp 32#i32)
              else
                if ((_root_.Decidable.decide (cp >= 1040#i32)) && (_root_.Decidable.decide (cp <= 1071#i32))) then
                  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add cp 32#i32)
                else
                  if ((_root_.Decidable.decide (cp >= 1024#i32)) && (_root_.Decidable.decide (cp <= 1039#i32))) then
                    _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add cp 80#i32)
                  else
                    if ((_root_.Decidable.decide (cp >= 65313#i32)) && (_root_.Decidable.decide (cp <= 65338#i32))) then
                      _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.add cp 32#i32)
                    else
                      _root_.Aeneas.Std.Result.ok cp

/-- `fn:hcl::unicode_cp_to_upper` -/
def unicode_cp_to_upper (cp : _root_.Aeneas.Std.I32) :
    _root_.Aeneas.Std.Result _root_.Aeneas.Std.I32 := do
  if ((_root_.Decidable.decide (cp >= 97#i32)) && (_root_.Decidable.decide (cp <= 122#i32))) then
    _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.sub cp 32#i32)
  else
    if cp < 128#i32 then
      _root_.Aeneas.Std.Result.ok cp
    else
      if (((_root_.Decidable.decide (cp >= 224#i32)) && (_root_.Decidable.decide (cp <= 246#i32))) || ((_root_.Decidable.decide (cp >= 248#i32)) && (_root_.Decidable.decide (cp <= 254#i32)))) then
        _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.sub cp 32#i32)
      else
        if cp = 255#i32 then
          _root_.Aeneas.Std.Result.ok 376#i32
        else
          if cp = 181#i32 then
            _root_.Aeneas.Std.Result.ok 924#i32
          else
            if cp = 305#i32 then
              _root_.Aeneas.Std.Result.ok 73#i32
            else
              if (((((((_root_.Decidable.decide (cp >= 257#i32)) && (_root_.Decidable.decide (cp <= 303#i32))) && ((_root_.Pion.I32.band cp 1#i32) == 1#i32)) || (((_root_.Decidable.decide (cp >= 307#i32)) && (_root_.Decidable.decide (cp <= 311#i32))) && ((_root_.Pion.I32.band cp 1#i32) == 1#i32))) || (((_root_.Decidable.decide (cp >= 314#i32)) && (_root_.Decidable.decide (cp <= 328#i32))) && ((_root_.Pion.I32.band cp 1#i32) == 0#i32))) || (((_root_.Decidable.decide (cp >= 331#i32)) && (_root_.Decidable.decide (cp <= 375#i32))) && ((_root_.Pion.I32.band cp 1#i32) == 1#i32))) || (((_root_.Decidable.decide (cp >= 378#i32)) && (_root_.Decidable.decide (cp <= 382#i32))) && ((_root_.Pion.I32.band cp 1#i32) == 0#i32))) then
                _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.sub cp 1#i32)
              else
                if ((_root_.Decidable.decide (cp >= 945#i32)) && (_root_.Decidable.decide (cp <= 961#i32))) then
                  _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.sub cp 32#i32)
                else
                  if ((_root_.Decidable.decide (cp >= 963#i32)) && (_root_.Decidable.decide (cp <= 971#i32))) then
                    _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.sub cp 32#i32)
                  else
                    if cp = 962#i32 then
                      _root_.Aeneas.Std.Result.ok 931#i32
                    else
                      if ((_root_.Decidable.decide (cp >= 1072#i32)) && (_root_.Decidable.decide (cp <= 1103#i32))) then
                        _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.sub cp 32#i32)
                      else
                        if ((_root_.Decidable.decide (cp >= 1104#i32)) && (_root_.Decidable.decide (cp <= 1119#i32))) then
                          _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.sub cp 80#i32)
                        else
                          if ((_root_.Decidable.decide (cp >= 65345#i32)) && (_root_.Decidable.decide (cp <= 65370#i32))) then
                            _root_.Aeneas.Std.Result.ok (_root_.Pion.I32.sub cp 32#i32)
                          else
                            _root_.Aeneas.Std.Result.ok cp

end hcl
