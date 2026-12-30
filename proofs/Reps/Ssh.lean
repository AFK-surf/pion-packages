import PionLean.Refine
import Models.Ssh
import Px.Ssh
open PionLean.Sem Aeneas.Std
set_option maxHeartbeats 1000000

instance Pt.ssh.CertType.instPlain : Plain Pt.ssh.CertType := {}
namespace Pt.ssh.CertType
deriving instance ReflBEq, LawfulBEq for Pt.ssh.CertType
end Pt.ssh.CertType
