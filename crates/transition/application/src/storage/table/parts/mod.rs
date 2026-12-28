use crate::storage::partition::Partition;
use crate::storage::partition::identifier::Identifier;
use crate::storage::table::reference::Reference;
use crate::storage::table::scheme::Scheme;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct TableParts {
    pub scheme: Scheme,
    pub identifier: Identifier,
    pub reference: Reference,
    pub partitions: Vec<Partition>,
}
