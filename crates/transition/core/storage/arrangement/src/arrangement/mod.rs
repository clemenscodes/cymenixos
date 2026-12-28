use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

pub mod parts;

use parts::ArrangementParts;
use transition_core_storage_disk::extent::Extent;
use transition_core_storage_partition::identifier::Identifier;
use transition_core_storage_partition::name::Name;
use transition_core_storage_partition::preservation::Preservation;
use transition_core_storage_partition::type_code::TypeCode;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Arrangement {
    name: Name,
    identifier: Identifier,
    type_code: TypeCode,
    extent: Extent,
    position: usize,
    table_name: Option<Name>,
    preservation: Preservation,
}

impl From<ArrangementParts> for Arrangement {
    fn from(parts: ArrangementParts) -> Self {
        let ArrangementParts {
            name,
            identifier,
            type_code,
            extent,
            position,
            table_name,
            preservation,
        } = parts;
        Self {
            name,
            identifier,
            type_code,
            extent,
            position,
            table_name,
            preservation,
        }
    }
}

impl From<Arrangement> for ArrangementParts {
    fn from(arrangement: Arrangement) -> Self {
        let Arrangement {
            name,
            identifier,
            type_code,
            extent,
            position,
            table_name,
            preservation,
        } = arrangement;
        Self {
            name,
            identifier,
            type_code,
            extent,
            position,
            table_name,
            preservation,
        }
    }
}

impl Arrangement {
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
    pub fn extent(&self) -> Extent {
        self.extent
    }

    #[must_use]
    pub fn position(&self) -> usize {
        self.position
    }

    #[must_use]
    pub fn maybe_table_name(&self) -> Option<&Name> {
        self.table_name.as_ref()
    }

    #[must_use]
    pub fn preservation(&self) -> Preservation {
        self.preservation
    }
}

impl Layer for Arrangement {
    type Layer = DomainLayer;
}

impl ValueObject for Arrangement {}
