use domain_driven_design_core::entity::Entity;
use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
pub mod parts;

use crate::identifier::Identifier;
use crate::kind::Kind;
use crate::name::Name;
use crate::preservation::Preservation;
use parts::PartitionParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Partition {
    name: Name,
    identifier: Identifier,
    kind: Kind,
    preservation: Preservation,
}

impl From<PartitionParts> for Partition {
    fn from(parts: PartitionParts) -> Self {
        let PartitionParts {
            name,
            identifier,
            kind,
            preservation,
        } = parts;
        Self {
            name,
            identifier,
            kind,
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
    pub fn kind(&self) -> Kind {
        self.kind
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
            kind: Kind::Data,
            preservation: Preservation::Foreign,
        };

        let partition = Partition::from(parts);

        assert_eq!(partition.name(), &Name::from("windows"));
        assert_eq!(partition.identifier(), &Identifier::from("abc"));
        assert_eq!(partition.kind(), Kind::Data);
        assert_eq!(partition.preservation(), Preservation::Foreign);
    }
}
