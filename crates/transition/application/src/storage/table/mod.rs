pub mod designation;
pub mod parts;
pub mod reference;
pub mod scheme;

use transition_core_storage_table::table;

use crate::storage::partition::Partition;
use crate::storage::partition::identifier::Identifier;
use crate::storage::table::reference::Reference;
use crate::storage::table::scheme::Scheme;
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

impl From<Table> for table::Table {
    fn from(table: Table) -> Self {
        let Table {
            scheme,
            identifier,
            reference,
            partitions,
        } = table;
        Self::from(table::parts::TableParts {
            scheme: scheme.into(),
            identifier: identifier.into(),
            reference: reference.into(),
            partitions: partitions.into_iter().map(Into::into).collect(),
        })
    }
}

impl From<table::Table> for Table {
    fn from(table: table::Table) -> Self {
        let table::parts::TableParts {
            scheme,
            identifier,
            reference,
            partitions,
        } = table.into();
        Self {
            scheme: scheme.into(),
            identifier: identifier.into(),
            reference: reference.into(),
            partitions: partitions.into_iter().map(Into::into).collect(),
        }
    }
}
