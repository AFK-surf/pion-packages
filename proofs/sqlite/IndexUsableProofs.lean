import ValueOrdProofs

open Aeneas Aeneas.Std Result
open sqlite_verify_core

namespace SqliteProofs

private def CoercionAccepted (affinity : IndexAffinity) (coercion : IndexCoercion) : Result Bool :=
  match coercion with
  | .IndexNoCoercion => ok true
  | .IndexTextCoercion => match affinity with | .TextAffinity => ok true | _ => ok false
  | .IndexNumericCoercion => index_numeric_affinity affinity

private theorem accepted_coercion (affinity : IndexAffinity) (coercion : IndexCoercion)
    (h : CoercionAccepted affinity coercion = ok true) :
    coercion = .IndexNoCoercion ∨ index_affinity_coercion affinity = ok coercion := by
  cases coercion <;> cases affinity <;>
    simp_all [CoercionAccepted, index_numeric_affinity, index_affinity_coercion]

private theorem coercion_total (a b : IndexAffinity) : ∃ c, index_comparison_coercion a b = ok c := by
  cases a <;> cases b <;> simp [index_comparison_coercion, index_affinity_coercion, index_numeric_affinity]

private theorem partial_index_matched (a : IndexAffinity) (ix query : Collation) (op : IndexPredicate)
    (rhs : IndexAffinity) (isPartial matched : Bool)
    (h : index_usable a ix query op rhs isPartial matched = ok true) (hp : isPartial = true) : matched = true := by
  cases isPartial <;> cases matched <;> simp_all [index_usable]

private theorem usable_ordered_comparison (a : IndexAffinity) (ix query : Collation)
    (op : IndexPredicate) (rhs : IndexAffinity) (isPartial matched : Bool)
    (h : index_usable a ix query op rhs isPartial matched = ok true)
    (hn : op ≠ .IndexIsNull) (hu : op ≠ .IndexUnsupported) :
    ix = query ∧ ∃ c, index_comparison_coercion a rhs = ok c ∧
      (c = .IndexNoCoercion ∨ index_affinity_coercion a = ok c) := by
  have hg : (isPartial && !matched) = false := by
    by_cases hp : isPartial = true
    · simp [hp, partial_index_matched a ix query op rhs isPartial matched h hp]
    · simp [Bool.eq_false_iff.mpr hp]
  unfold index_usable at h
  simp only [hg, Bool.false_eq_true, ite_false] at h
  have htest : (do
    let collation ← (match (ix, query) with
      | (.Binary, .Binary) | (.NoCase, .NoCase) | (.RTrim, .RTrim) => ok true
      | _ => ok false)
    if collation then do
      let c ← index_comparison_coercion a rhs
      CoercionAccepted a c
    else ok false) = ok true := by
    cases op <;> try contradiction
    all_goals cases ix <;> cases query <;> simp [CoercionAccepted] at h ⊢ <;> exact h
  have hcoll : ix = query := by
    cases ix <;> cases query <;> simp_all
  subst query
  obtain ⟨c, hc⟩ := coercion_total a rhs
  have hgood : CoercionAccepted a c = ok true := by
    cases ix <;> simp [hc] at htest <;> exact htest
  exact ⟨rfl, c, hc, accepted_coercion a c hgood⟩

/-- The SQL layer supplies SQLite's coercion on values. For a stored key the
    coercion selected by its own affinity is already reflected in the key. -/
def IndexCoercions (coerce : IndexCoercion → DiskVal → DiskVal)
    (affinity : IndexAffinity) (key : DiskVal) : Prop :=
  coerce .IndexNoCoercion key = key ∧
  ∀ c, index_affinity_coercion affinity = ok c → coerce c key = key

/-- The comparison operator's seek and stop conditions for ascending keys. -/
def indexLower (op : IndexPredicate) (order : Int) : Bool :=
  match op with
  | .IndexEq | .IndexIsNull | .IndexGe => decide (0 ≤ order)
  | .IndexGt => decide (0 < order)
  | _ => true

def indexUpper (op : IndexPredicate) (order : Int) : Bool :=
  match op with
  | .IndexEq | .IndexLe | .IndexIsNull => decide (order ≤ 0)
  | .IndexLt => decide (order < 0)
  | .IndexUnsupported => false
  | _ => true

private def sqlIndexComparison (op : IndexPredicate) (order : Int) : Prop :=
  match op with
  | .IndexEq => order = 0
  | .IndexLt => order < 0
  | .IndexLe => order ≤ 0
  | .IndexGt => order > 0
  | .IndexGe => order ≥ 0
  | _ => False

private theorem comparison_in_bounds (op : IndexPredicate) (order : Int)
    (h : sqlIndexComparison op order) :
    indexLower op order = true ∧ indexUpper op order = true := by
  cases op <;> simp_all [sqlIndexComparison, indexLower, indexUpper]

private def isSqlNull (v : DiskVal) : Prop := storage_class v = ok 0#i32

private theorem compare_null_key (v : DiskVal) (e : TextEnc) (c : Collation) (h : isSqlNull v) :
    compare_values v .Null e c = ok 0#i32 := by
  unfold isSqlNull at h
  have hz : storage_class .Null = ok 0#i32 := rfl
  simp only [compare_values, h, hz, bind_ok, ne_eq, not_true_eq_false, ite_false, ite_true]

/-- Full scan truth after SQL coercion. Comparisons with SQL NULL are never
    true. The null test does not coerce either operand or consult collation. -/
def indexTablePredicate (coerce : IndexCoercion → DiskVal → DiskVal)
    (affinity rhsType : IndexAffinity) (op : IndexPredicate) (e : TextEnc)
    (collation : Collation) (key rhs : DiskVal) : Prop :=
  match op with
  | .IndexIsNull => isSqlNull key
  | .IndexUnsupported => False
  | _ =>
    ∃ c sign, index_comparison_coercion affinity rhsType = ok c ∧
      ¬ isSqlNull (coerce c key) ∧ ¬ isSqlNull (coerce c rhs) ∧
      compare_values (coerce c key) (coerce c rhs) e collation = ok sign ∧
      sqlIndexComparison op sign.val

def indexBound (coerce : IndexCoercion → DiskVal → DiskVal)
    (a rhsType : IndexAffinity) (op : IndexPredicate) (rhs : DiskVal) : Result DiskVal :=
  match op with
  | .IndexIsNull => ok .Null
  | _ => do
    let c ← index_comparison_coercion a rhsType
    ok (coerce c rhs)

private theorem index_term_has_range (coerce : IndexCoercion → DiskVal → DiskVal)
    (a rhsType : IndexAffinity) (op : IndexPredicate) (e : TextEnc) (ix query : Collation)
    (isPartial matched : Bool) (key rhs bound : DiskVal)
    (huse : index_usable a ix query op rhsType isPartial matched = ok true)
    (hkey : IndexCoercions coerce a key)
    (hbound : indexBound coerce a rhsType op rhs = ok bound)
    (hquery : indexTablePredicate coerce a rhsType op e query key rhs) :
    ∃ sign, compare_values key bound e ix = ok sign ∧
      indexLower op sign.val = true ∧ indexUpper op sign.val = true := by
  by_cases hn : op = .IndexIsNull
  · subst op
    have hb : bound = .Null := (Result.ok_injective hbound).symm
    rw [hb]
    exact ⟨0#i32, compare_null_key key e ix hquery, by decide, by decide⟩
  have hu : op ≠ .IndexUnsupported := by rintro rfl; exact hquery
  have hq : ∃ c sign, index_comparison_coercion a rhsType = ok c ∧
      compare_values (coerce c key) (coerce c rhs) e query = ok sign ∧
      sqlIndexComparison op sign.val := by
    cases op <;> try contradiction
    all_goals
      obtain ⟨c, sign, hc, _, _, hcmp, hcnd⟩ := hquery
      exact ⟨c, sign, hc, hcmp, hcnd⟩
  obtain ⟨c, sign, hc, hcmp, hcnd⟩ := hq
  obtain ⟨rfl, c', hc', ha⟩ := usable_ordered_comparison a ix query op rhsType isPartial matched huse hn hu
  have hcoercion := Result.ok_injective (hc'.symm.trans hc)
  subst c'
  have hs : coerce c key = key := ha.elim (fun h => h ▸ hkey.1) (hkey.2 _)
  have hb : coerce c rhs = bound := by
    cases op <;> try contradiction
    all_goals simpa [indexBound, hc] using hbound
  rw [hs, hb] at hcmp
  exact ⟨sign, hcmp, comparison_in_bounds op sign.val hcnd⟩

private theorem mem_take_through {α : Type} (p : α → Bool) (rows : List α)
    (sorted : rows.Pairwise (fun earlier later => p later = true → p earlier = true))
    (row : α) (hm : row ∈ rows) (hp : p row = true) :
    row ∈ rows.takeWhile p := by
  induction rows with
  | nil => cases hm
  | cons first rest ih =>
    obtain ⟨hfirst, hrest⟩ := List.pairwise_cons.mp sorted
    rcases List.mem_cons.mp hm with rfl | hm
    · simp [hp]
    · have hmem := List.mem_cons_of_mem first (ih hrest hm)
      simpa [hfirst row hm hp] using hmem

private theorem mem_seek_through {α : Type} (seek stop : α → Bool) (rows : List α)
    (sorted : rows.Pairwise (fun earlier later => stop later = true → stop earlier = true))
    (row : α) (hm : row ∈ rows) (hs : seek row = true) (ht : stop row = true) :
    row ∈ (rows.dropWhile fun r => !seek r).takeWhile stop := by
  induction rows with
  | nil => cases hm
  | cons first rest ih =>
    by_cases hf : seek first = true
    · simpa [hf] using mem_take_through stop (first :: rest) sorted row hm ht
    · rw [List.dropWhile_cons_of_pos (by simp [Bool.eq_false_iff.mpr hf])]
      rcases List.mem_cons.mp hm with rfl | hmem
      · contradiction
      · exact ih (List.pairwise_cons.mp sorted).2 hmem

/-- Bounds obtained by comparing stored keys and the computed search key with
    the extracted comparator. A comparison failure ends an active scan. Sorted
    indexes provide monotonicity of the upper bound along the scan. -/
def indexRangeScan {Row : Type} (op : IndexPredicate) (e : TextEnc) (coll : Collation)
    (key : Row → DiskVal) (bound : DiskVal) (entries : List Row) : List Row :=
  let seek := fun row => match (compare_values (key row) bound e coll).match with
    | .ok sign => indexLower op sign.val
    | _ => false
  let stop := fun row => match (compare_values (key row) bound e coll).match with
    | .ok sign => indexUpper op sign.val
    | _ => false
  (entries.dropWhile fun row => !seek row).takeWhile stop

def IndexUpperMonotone {Row : Type} (op : IndexPredicate) (e : TextEnc) (coll : Collation)
    (key : Row → DiskVal) (bound : DiskVal) (entries : List Row) : Prop :=
  let upper := fun row => match (compare_values (key row) bound e coll).match with
    | .ok sign => indexUpper op sign.val
    | _ => false
  entries.Pairwise (fun earlier later => upper later = true → upper earlier = true)

/-- For an eligible leading term, a row that passes the full scan belongs to
    the bounded index scan. Completeness of the stored index and the
    planner's proof of the partial-index predicate are explicit premises. -/
theorem index_usable_no_false_negatives {Row : Type}
    (coerce : IndexCoercion → DiskVal → DiskVal) (a rhsType : IndexAffinity)
    (op : IndexPredicate) (e : TextEnc) (ix query : Collation) (isPartial matched : Bool)
    (key : Row → DiskVal) (rhs bound : DiskVal) (rows entries : List Row) (indexed : Row → Prop)
    (huse : index_usable a ix query op rhsType isPartial matched = ok true)
    (hbound : indexBound coerce a rhsType op rhs = ok bound)
    (hkeys : ∀ row ∈ rows, IndexCoercions coerce a (key row))
    (hcomplete : ∀ row ∈ rows, (isPartial = true → indexed row) → row ∈ entries)
    (himplies : matched = true → ∀ row ∈ rows,
      indexTablePredicate coerce a rhsType op e query (key row) rhs → indexed row)
    (hsorted : IndexUpperMonotone op e ix key bound entries)
    (row : Row) (hr : row ∈ rows) (hq : indexTablePredicate coerce a rhsType op e query (key row) rhs) :
    row ∈ indexRangeScan op e ix key bound entries := by
  have hm := hcomplete row hr (fun hp => himplies (partial_index_matched _ _ _ _ _ _ _ huse hp) row hr hq)
  obtain ⟨sign, hs, hlo, hhi⟩ := index_term_has_range _ _ _ _ _ _ _ _ _ _ _ _ huse (hkeys row hr) hbound hq
  unfold indexRangeScan
  apply mem_seek_through _ _ _ hsorted row hm
  · simpa [hs] using hlo
  · simpa [hs] using hhi

end SqliteProofs
