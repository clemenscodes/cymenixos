use crate::designation::Designation;
use crate::scheme::identity::Identity;
use crate::scheme::limit::Limit;
use crate::scheme::reserve::Reserve;
use crate::scheme::slots::Slots;
use crate::scheme::type_codes::TypeCodes;
use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SchemeParts {
    pub designation: Designation,
    pub identity: Identity,
    pub reserve: Reserve,
    pub slots: Slots,
    pub limit: Limit,
    pub type_codes: TypeCodes,
}

impl Layer for SchemeParts {
    type Layer = DomainLayer;
}

impl ValueObject for SchemeParts {}
