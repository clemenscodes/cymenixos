use alloc::vec::Vec;

use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

pub mod parts;

use transition_core_storage_partition::identifier::Identifier;
use transition_core_storage_partition::partition::Partition;

use crate::reference::Reference;
use crate::scheme::Scheme;
use parts::TableParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Table {
    scheme: Scheme,
    identifier: Identifier,
    reference: Reference,
    partitions: Vec<Partition>,
}

impl From<TableParts> for Table {
    fn from(parts: TableParts) -> Self {
        let TableParts {
            scheme,
            identifier,
            reference,
            partitions,
        } = parts;
        Self {
            scheme,
            identifier,
            reference,
            partitions,
        }
    }
}

impl From<Table> for TableParts {
    fn from(table: Table) -> Self {
        let Table {
            scheme,
            identifier,
            reference,
            partitions,
        } = table;
        Self {
            scheme,
            identifier,
            reference,
            partitions,
        }
    }
}

impl Table {
    #[must_use]
    pub fn scheme(&self) -> &Scheme {
        &self.scheme
    }

    #[must_use]
    pub fn identifier(&self) -> &Identifier {
        &self.identifier
    }

    #[must_use]
    pub fn reference(&self) -> Reference {
        self.reference
    }

    #[must_use]
    pub fn partitions(&self) -> &[Partition] {
        &self.partitions
    }
}

impl Layer for Table {
    type Layer = DomainLayer;
}

impl ValueObject for Table {}
