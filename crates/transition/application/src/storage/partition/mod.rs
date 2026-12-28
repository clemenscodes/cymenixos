pub mod identifier;
pub mod name;
pub mod parts;
pub mod preservation;
pub mod type_code;

use transition_core_storage_partition::partition;

use crate::storage::partition::identifier::Identifier;
use crate::storage::partition::name::Name;
use crate::storage::partition::preservation::Preservation;
use crate::storage::partition::type_code::TypeCode;
use parts::PartitionParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Partition {
    name: Name,
    identifier: Identifier,
    type_code: TypeCode,
    preservation: Preservation,
}

impl From<PartitionParts> for Partition {
    fn from(parts: PartitionParts) -> Self {
        let PartitionParts {
            name,
            identifier,
            type_code,
            preservation,
        } = parts;
        Self {
            name,
            identifier,
            type_code,
            preservation,
        }
    }
}

impl Partition {
    #[must_use]
    pub fn name(&self) -> &Name {
        &self.name
    }

    #[must_use]
    pub fn identifier(&self) -> &Identifier {
        &self.identifier
    }

    #[must_use]
    pub fn type_code(&self) -> &TypeCode {
        &self.type_code
    }

    #[must_use]
    pub fn preservation(&self) -> Preservation {
        self.preservation
    }
}

impl From<Partition> for partition::Partition {
    fn from(partition: Partition) -> Self {
        let Partition {
            name,
            identifier,
            type_code,
            preservation,
        } = partition;
        Self::from(partition::parts::PartitionParts {
            name: name.into(),
            identifier: identifier.into(),
            type_code: type_code.into(),
            preservation: preservation.into(),
        })
    }
}

impl From<partition::Partition> for Partition {
    fn from(partition: partition::Partition) -> Self {
        let partition::parts::PartitionParts {
            name,
            identifier,
            type_code,
            preservation,
        } = partition.into();
        Self {
            name: name.into(),
            identifier: identifier.into(),
            type_code: type_code.into(),
            preservation: preservation.into(),
        }
    }
}
