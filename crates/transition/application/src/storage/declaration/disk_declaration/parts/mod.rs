use crate::storage::declaration::namespace::Namespace;
use crate::storage::declaration::role::Role;
use crate::storage::declaration::serial::Serial;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DiskDeclarationParts {
    pub role: Role,
    pub serial: Serial,
    pub namespace: Option<Namespace>,
}
