use domain_driven_design_application::entity::Entity;
use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;

pub mod parts;

use crate::identifier::Identifier;
use crate::name::Name;
use crate::preservation::Preservation;
use crate::type_code::TypeCode;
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

impl From<Partition> for PartitionParts {
    fn from(partition: Partition) -> Self {
        let Partition {
            name,
            identifier,
            type_code,
            preservation,
        } = partition;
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

impl Layer for Partition {
    type Layer = DomainLayer;
}

impl Entity for Partition {
    type Identity = Name;

    fn identity(&self) -> &Self::Identity {
        &self.name
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_partition_yields_its_parts() {
        let parts = PartitionParts {
            name: Name::from("windows"),
            identifier: Identifier::from("ABC"),
            type_code: TypeCode::from("0FC63DAF-8483-4772-8E79-3D69D8477DE4"),
            preservation: Preservation::Foreign,
        };

        let partition = Partition::from(parts);

        assert_eq!(partition.name(), &Name::from("windows"));
        assert_eq!(partition.identifier(), &Identifier::from("abc"));
        assert_eq!(
            partition.type_code(),
            &TypeCode::from("0fc63daf-8483-4772-8e79-3d69d8477de4")
        );
        assert_eq!(partition.preservation(), Preservation::Foreign);
    }
}
