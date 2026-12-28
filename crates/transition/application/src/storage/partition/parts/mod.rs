use crate::storage::partition::identifier::Identifier;
use crate::storage::partition::name::Name;
use crate::storage::partition::preservation::Preservation;
use crate::storage::partition::type_code::TypeCode;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PartitionParts {
    pub name: Name,
    pub identifier: Identifier,
    pub type_code: TypeCode,
    pub preservation: Preservation,
}
