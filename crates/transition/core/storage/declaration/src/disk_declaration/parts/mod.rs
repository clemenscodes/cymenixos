use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::namespace::Namespace;
use crate::role::Role;
use crate::serial::Serial;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DiskDeclarationParts {
    pub role: Role,
    pub serial: Serial,
    pub namespace: Option<Namespace>,
}

impl Layer for DiskDeclarationParts {
    type Layer = DomainLayer;
}

impl ValueObject for DiskDeclarationParts {}
