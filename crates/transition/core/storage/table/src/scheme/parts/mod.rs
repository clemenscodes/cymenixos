use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

use crate::designation::Designation;
use crate::scheme::carrier::Carrier;
use crate::scheme::identity::Identity;
use crate::scheme::limit::Limit;
use crate::scheme::reserve::Reserve;
use crate::scheme::slots::Slots;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SchemeParts {
    pub designation: Designation,
    pub identity: Identity,
    pub reserve: Reserve,
    pub slots: Slots,
    pub limit: Limit,
    pub carrier: Carrier,
}

impl Layer for SchemeParts {
    type Layer = DomainLayer;
}

impl ValueObject for SchemeParts {}
