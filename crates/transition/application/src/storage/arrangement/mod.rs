pub mod layout;
pub mod layout_error;
pub mod parts;
pub mod slot;

use transition_core_storage_arrangement::arrangement;

use crate::storage::disk::extent::Extent;
use crate::storage::partition::identifier::Identifier;
use crate::storage::partition::name::Name;
use crate::storage::partition::preservation::Preservation;
use crate::storage::partition::type_code::TypeCode;
use parts::ArrangementParts;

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

impl From<arrangement::Arrangement> for Arrangement {
    fn from(arrangement: arrangement::Arrangement) -> Self {
        let arrangement::parts::ArrangementParts {
            name,
            identifier,
            type_code,
            extent,
            position,
            table_name,
            preservation,
        } = arrangement.into();
        Self {
            name: name.into(),
            identifier: identifier.into(),
            type_code: type_code.into(),
            extent: extent.into(),
            position,
            table_name: table_name.map(Into::into),
            preservation: preservation.into(),
        }
    }
}
