use transition_core_storage_inventory::entry;

pub mod parts;

use crate::storage::disk::extent::Extent;
use crate::storage::partition::identifier::Identifier;
use crate::storage::partition::name::Name;
use crate::storage::partition::type_code::TypeCode;

use crate::storage::inventory::node::Node;
use parts::EntryParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Entry {
    node: Node,
    position: usize,
    extent: Extent,
    type_code: TypeCode,
    identifier: Identifier,
    name: Option<Name>,
}

impl From<EntryParts> for Entry {
    fn from(parts: EntryParts) -> Self {
        let EntryParts {
            node,
            position,
            extent,
            type_code,
            identifier,
            name,
        } = parts;
        Self {
            node,
            position,
            extent,
            type_code,
            identifier,
            name,
        }
    }
}

impl Entry {
    #[must_use]
    pub fn node(&self) -> &Node {
        &self.node
    }

    #[must_use]
    pub fn position(&self) -> usize {
        self.position
    }

    #[must_use]
    pub fn extent(&self) -> Extent {
        self.extent
    }

    #[must_use]
    pub fn type_code(&self) -> &TypeCode {
        &self.type_code
    }

    #[must_use]
    pub fn identifier(&self) -> &Identifier {
        &self.identifier
    }

    #[must_use]
    pub fn maybe_name(&self) -> Option<&Name> {
        self.name.as_ref()
    }
}

impl From<Entry> for entry::Entry {
    fn from(entry: Entry) -> Self {
        let Entry {
            node,
            position,
            extent,
            type_code,
            identifier,
            name,
        } = entry;
        Self::from(entry::parts::EntryParts {
            node: node.into(),
            position,
            extent: extent.into(),
            type_code: type_code.into(),
            identifier: identifier.into(),
            name: name.map(Into::into),
        })
    }
}

impl From<entry::Entry> for Entry {
    fn from(entry: entry::Entry) -> Self {
        let entry::parts::EntryParts {
            node,
            position,
            extent,
            type_code,
            identifier,
            name,
        } = entry.into();
        Self {
            node: node.into(),
            position,
            extent: extent.into(),
            type_code: type_code.into(),
            identifier: identifier.into(),
            name: name.map(Into::into),
        }
    }
}
