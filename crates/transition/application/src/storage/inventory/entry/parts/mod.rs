use crate::storage::disk::extent::Extent;
use crate::storage::inventory::node::Node;
use crate::storage::partition::identifier::Identifier;
use crate::storage::partition::name::Name;
use crate::storage::partition::type_code::TypeCode;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct EntryParts {
    pub node: Node,
    pub position: usize,
    pub extent: Extent,
    pub type_code: TypeCode,
    pub identifier: Identifier,
    pub name: Option<Name>,
}
