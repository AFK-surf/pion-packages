import PionLean.Refine
import Models.Uuid
import Px.Uuid
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.uuid.Ulid.instPlain : Plain Pt.uuid.Ulid := {}
instance Pt.uuid.Uuid.instPlain : Plain Pt.uuid.Uuid := {}
instance Pt.uuid.UlidError.instPlain : Plain Pt.uuid.UlidError := {}
instance Pt.uuid.UuidError.instPlain : Plain Pt.uuid.UuidError := {}
instance Pt.uuid.UuidVariant.instPlain : Plain Pt.uuid.UuidVariant := {}
namespace Pt.uuid.UuidVariant
deriving instance ReflBEq, LawfulBEq for Pt.uuid.UuidVariant
end Pt.uuid.UuidVariant
instance Pt.uuid.UuidVersion.instPlain : Plain Pt.uuid.UuidVersion := {}
