use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;
pub mod identity;
pub mod limit;
pub mod parts;
pub mod reserve;
pub mod slots;
pub mod type_codes;

use crate::designation::Designation;
use identity::Identity;
use limit::Limit;
use parts::SchemeParts;
use reserve::Reserve;
use slots::Slots;
use type_codes::TypeCodes;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Scheme {
    designation: Designation,
    identity: Identity,
    reserve: Reserve,
    slots: Slots,
    limit: Limit,
    type_codes: TypeCodes,
}

impl From<SchemeParts> for Scheme {
    fn from(parts: SchemeParts) -> Self {
        let SchemeParts {
            designation,
            identity,
            reserve,
            slots,
            limit,
            type_codes,
        } = parts;
        Self {
            designation,
            identity,
            reserve,
            slots,
            limit,
            type_codes,
        }
    }
}

impl Scheme {
    #[must_use]
    pub fn designation(&self) -> &Designation {
        &self.designation
    }

    #[must_use]
    pub fn identity(&self) -> Identity {
        self.identity
    }

    #[must_use]
    pub fn reserve(&self) -> Reserve {
        self.reserve
    }

    #[must_use]
    pub fn slots(&self) -> &Slots {
        &self.slots
    }

    #[must_use]
    pub fn limit(&self) -> &Limit {
        &self.limit
    }

    #[must_use]
    pub fn type_codes(&self) -> &TypeCodes {
        &self.type_codes
    }
}

impl Layer for Scheme {
    type Layer = DomainLayer;
}

impl ValueObject for Scheme {}
