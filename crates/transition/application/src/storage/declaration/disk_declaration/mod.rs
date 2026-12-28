pub mod parts;

use crate::storage::declaration::namespace::Namespace;
use crate::storage::declaration::role::Role;
use crate::storage::declaration::serial::Serial;
use parts::DiskDeclarationParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DiskDeclaration {
    role: Role,
    serial: Serial,
    namespace: Option<Namespace>,
}

impl From<DiskDeclarationParts> for DiskDeclaration {
    fn from(parts: DiskDeclarationParts) -> Self {
        let DiskDeclarationParts {
            role,
            serial,
            namespace,
        } = parts;
        Self {
            role,
            serial,
            namespace,
        }
    }
}

impl DiskDeclaration {
    #[must_use]
    pub fn role(&self) -> &Role {
        &self.role
    }

    #[must_use]
    pub fn serial(&self) -> &Serial {
        &self.serial
    }

    #[must_use]
    pub fn maybe_namespace(&self) -> Option<&Namespace> {
        self.namespace.as_ref()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_disk_retains_its_role_its_serial_and_its_namespace() {
        let parts = DiskDeclarationParts {
            role: Role::from("target"),
            serial: Serial::from("S6B0NL0W000001"),
            namespace: Some(Namespace::from(1)),
        };

        let disk = DiskDeclaration::from(parts);

        assert_eq!(disk.role(), &Role::from("target"));
        assert_eq!(disk.serial(), &Serial::from("S6B0NL0W000001"));
        assert_eq!(disk.maybe_namespace(), Some(&Namespace::from(1)));
    }
}
