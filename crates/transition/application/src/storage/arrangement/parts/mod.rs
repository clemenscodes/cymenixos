use crate::storage::disk::extent::Extent;
use crate::storage::partition::identifier::Identifier;
use crate::storage::partition::name::Name;
use crate::storage::partition::preservation::Preservation;
use crate::storage::partition::type_code::TypeCode;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ArrangementParts {
    pub name: Name,
    pub identifier: Identifier,
    pub type_code: TypeCode,
    pub extent: Extent,
    pub position: usize,
    pub table_name: Option<Name>,
    pub preservation: Preservation,
}
