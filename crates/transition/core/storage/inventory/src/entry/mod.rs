use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

pub mod parts;

use transition_core_storage_disk::extent::Extent;
use transition_core_storage_partition::identifier::Identifier;
use transition_core_storage_partition::name::Name;
use transition_core_storage_partition::type_code::TypeCode;

use crate::node::Node;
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

impl From<Entry> for EntryParts {
    fn from(entry: Entry) -> Self {
        let Entry {
            node,
            position,
            extent,
            type_code,
            identifier,
            name,
        } = entry;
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

impl Layer for Entry {
    type Layer = DomainLayer;
}

impl ValueObject for Entry {}
