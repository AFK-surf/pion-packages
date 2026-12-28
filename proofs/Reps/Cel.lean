import PionLean.Refine
import Models.Cel
import Px.Cel
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000


def Pt.cel.CelType.relT (H : Heap) (F : Locs) : _root_.cel.CelType → Pt.cel.CelType → Prop
  | .Dyn, .Dyn_ => True
  | .Null, .Null => True
  | .Bool, .Bool_ => True
  | .Int, .Int_ => True
  | .UInt, .UInt => True
  | .Double, .Double => True
  | .String, .String_ => True
  | .Bytes, .Bytes => True
  | .List x0, .List_ y0 => Pt.cel.CelType.relT H F x0 y0
  | .Map x0 x1, .Map y0 y1 => Pt.cel.CelType.relT H F x0 y0 ∧ Pt.cel.CelType.relT H F x1 y1
  | .Timestamp, .Timestamp => True
  | .Duration, .Duration => True
  | .«Type», .Type_ => True
  | _, _ => False
theorem Pt.cel.CelType.relT_mono {H : Heap} {F F' : Locs} (h : ∀ l, F l → F' l) (x : _root_.cel.CelType) : ∀ y, Pt.cel.CelType.relT H F x y → Pt.cel.CelType.relT H F' x y := by
  induction x with
  | Dyn   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | Null   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | Bool   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | Int   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | UInt   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | Double   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | String   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | Bytes   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | List x0 ih0 => intro y; cases y <;> first | exact fun h => h.elim | exact fun h0 => ih0 _ h0
  | Map x0 x1 ih0 ih1 => intro y; cases y <;> first | exact fun h => h.elim | exact fun ⟨h0, h1⟩ => ⟨ih0 _ h0, ih1 _ h1⟩
  | Timestamp   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | Duration   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | «Type»   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
theorem Pt.cel.CelType.relT_frame {H H' : Heap} {F : Locs} (h : ∀ l, F l → Iris.Std.get? H' l = Iris.Std.get? H l) (x : _root_.cel.CelType) : ∀ y, Pt.cel.CelType.relT H F x y → Pt.cel.CelType.relT H' F x y := by
  induction x with
  | Dyn   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | Null   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | Bool   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | Int   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | UInt   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | Double   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | String   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | Bytes   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | List x0 ih0 => intro y; cases y <;> first | exact fun h => h.elim | exact fun h0 => ih0 _ h0
  | Map x0 x1 ih0 ih1 => intro y; cases y <;> first | exact fun h => h.elim | exact fun ⟨h0, h1⟩ => ⟨ih0 _ h0, ih1 _ h1⟩
  | Timestamp   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | Duration   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | «Type»   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
instance Pt.cel.CelType.instRep : Rep _root_.cel.CelType Pt.cel.CelType where
  rel := Pt.cel.CelType.relT
  mono h := Pt.cel.CelType.relT_mono h _ _
  frame h := Pt.cel.CelType.relT_frame h _ _
theorem Pt.cel.CelType.relT_nl {H : Heap} {F : Locs} (x : _root_.cel.CelType) : ∀ y, Pt.cel.CelType.relT H F x y → Pt.cel.CelType.relT H Locs.none x y := by
  induction x with
  | Dyn   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | Null   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | Bool   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | Int   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | UInt   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | Double   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | String   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | Bytes   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | List x0 ih0 => intro y; cases y <;> first | exact fun h => h.elim | exact fun h0 => ih0 _ h0
  | Map x0 x1 ih0 ih1 => intro y; cases y <;> first | exact fun h => h.elim | exact fun ⟨h0, h1⟩ => ⟨ih0 _ h0, ih1 _ h1⟩
  | Timestamp   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | Duration   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
  | «Type»   => intro y; cases y <;> first | exact fun h => h.elim | exact fun _ => trivial
instance Pt.cel.CelType.instNoLocs : NoLocs _root_.cel.CelType := ⟨Pt.cel.CelType.relT_nl _ _⟩
theorem Pt.cel.CelType.Dyn_.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.cel.CelType.Dyn ) (Pt.cel.CelType.Dyn_ )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.cel.CelType.Dyn_.make {H : Heap}    : H.rep .none (_root_.cel.CelType.Dyn ) (Pt.cel.CelType.Dyn_ ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_cel_CelType_Dyn_" : tactic => `(tactic| exact Pt.cel.CelType.Dyn_.make)
theorem Pt.cel.CelType.Null.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.cel.CelType.Null ) (Pt.cel.CelType.Null )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.cel.CelType.Null.make {H : Heap}    : H.rep .none (_root_.cel.CelType.Null ) (Pt.cel.CelType.Null ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_cel_CelType_Null" : tactic => `(tactic| exact Pt.cel.CelType.Null.make)
theorem Pt.cel.CelType.Bool_.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.cel.CelType.Bool ) (Pt.cel.CelType.Bool_ )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.cel.CelType.Bool_.make {H : Heap}    : H.rep .none (_root_.cel.CelType.Bool ) (Pt.cel.CelType.Bool_ ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_cel_CelType_Bool_" : tactic => `(tactic| exact Pt.cel.CelType.Bool_.make)
theorem Pt.cel.CelType.Int_.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.cel.CelType.Int ) (Pt.cel.CelType.Int_ )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.cel.CelType.Int_.make {H : Heap}    : H.rep .none (_root_.cel.CelType.Int ) (Pt.cel.CelType.Int_ ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_cel_CelType_Int_" : tactic => `(tactic| exact Pt.cel.CelType.Int_.make)
theorem Pt.cel.CelType.UInt.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.cel.CelType.UInt ) (Pt.cel.CelType.UInt )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.cel.CelType.UInt.make {H : Heap}    : H.rep .none (_root_.cel.CelType.UInt ) (Pt.cel.CelType.UInt ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_cel_CelType_UInt" : tactic => `(tactic| exact Pt.cel.CelType.UInt.make)
theorem Pt.cel.CelType.Double.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.cel.CelType.Double ) (Pt.cel.CelType.Double )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.cel.CelType.Double.make {H : Heap}    : H.rep .none (_root_.cel.CelType.Double ) (Pt.cel.CelType.Double ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_cel_CelType_Double" : tactic => `(tactic| exact Pt.cel.CelType.Double.make)
theorem Pt.cel.CelType.String_.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.cel.CelType.String ) (Pt.cel.CelType.String_ )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.cel.CelType.String_.make {H : Heap}    : H.rep .none (_root_.cel.CelType.String ) (Pt.cel.CelType.String_ ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_cel_CelType_String_" : tactic => `(tactic| exact Pt.cel.CelType.String_.make)
theorem Pt.cel.CelType.Bytes.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.cel.CelType.Bytes ) (Pt.cel.CelType.Bytes )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.cel.CelType.Bytes.make {H : Heap}    : H.rep .none (_root_.cel.CelType.Bytes ) (Pt.cel.CelType.Bytes ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_cel_CelType_Bytes" : tactic => `(tactic| exact Pt.cel.CelType.Bytes.make)
theorem Pt.cel.CelType.List_.inv {H : Heap} {F : Locs} {x0 : _root_.cel.CelType} {y0 : _} (h : H.rep F (_root_.cel.CelType.List x0) (Pt.cel.CelType.List_ y0)) : H.rep F x0 y0 := by
  have h0 := h.rel
  exact ⟨h0, h.dom⟩
theorem Pt.cel.CelType.List_.make {H : Heap} {F0 : Locs} {x0 : _root_.cel.CelType} {y0 : _} (h0 : H.rep F0 x0 y0) : H.rep F0 (_root_.cel.CelType.List x0) (Pt.cel.CelType.List_ y0) := by
  refine ⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    exact h0.dom l h
macro "pclose_cel_CelType_List_" : tactic => `(tactic| exact Pt.cel.CelType.List_.make (by prep))
theorem Pt.cel.CelType.Map.inv {H : Heap} {F : Locs} {x0 : _root_.cel.CelType} {y0 : _} {x1 : _root_.cel.CelType} {y1 : _} (h : H.rep F (_root_.cel.CelType.Map x0 x1) (Pt.cel.CelType.Map y0 y1)) : H.rep F x0 y0 ∧ H.rep F x1 y1 := by
  have ⟨h0, h1⟩ := h.rel
  exact ⟨⟨h0, h.dom⟩, ⟨h1, h.dom⟩⟩
theorem Pt.cel.CelType.Map.make {H : Heap} {F0 F1 : Locs} {x0 : _root_.cel.CelType} {y0 : _} {x1 : _root_.cel.CelType} {y1 : _} (h0 : H.rep F0 x0 y0) (h1 : H.rep F1 x1 y1) : H.rep (F0.or F1) (_root_.cel.CelType.Map x0 x1) (Pt.cel.CelType.Map y0 y1) := by
  refine ⟨⟨Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h0.rel, Rep.mono (fun l h => by (try simp only [Locs.or]); tauto) h1.rel⟩, ?_⟩
  exact by
    intro l h; (try simp only [Locs.or] at h)
    repeat' first | exact h0.dom l h | exact h1.dom l h | rcases h with h | h
macro "pclose_cel_CelType_Map" : tactic => `(tactic| exact Pt.cel.CelType.Map.make (by prep) (by prep))
theorem Pt.cel.CelType.Timestamp.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.cel.CelType.Timestamp ) (Pt.cel.CelType.Timestamp )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.cel.CelType.Timestamp.make {H : Heap}    : H.rep .none (_root_.cel.CelType.Timestamp ) (Pt.cel.CelType.Timestamp ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_cel_CelType_Timestamp" : tactic => `(tactic| exact Pt.cel.CelType.Timestamp.make)
theorem Pt.cel.CelType.Duration.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.cel.CelType.Duration ) (Pt.cel.CelType.Duration )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.cel.CelType.Duration.make {H : Heap}    : H.rep .none (_root_.cel.CelType.Duration ) (Pt.cel.CelType.Duration ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_cel_CelType_Duration" : tactic => `(tactic| exact Pt.cel.CelType.Duration.make)
theorem Pt.cel.CelType.Type_.inv {H : Heap} {F : Locs}  (h : H.rep F (_root_.cel.CelType.«Type» ) (Pt.cel.CelType.Type_ )) : True := by
  have h0 := h.rel
  exact trivial
theorem Pt.cel.CelType.Type_.make {H : Heap}    : H.rep .none (_root_.cel.CelType.«Type» ) (Pt.cel.CelType.Type_ ) := by
  refine ⟨trivial, ?_⟩
  exact fun _ h => h.elim
macro "pclose_cel_CelType_Type_" : tactic => `(tactic| exact Pt.cel.CelType.Type_.make)
