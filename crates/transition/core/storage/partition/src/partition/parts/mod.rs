use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

use crate::identifier::Identifier;
use crate::name::Name;
use crate::preservation::Preservation;
use crate::type_code::TypeCode;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PartitionParts {
    pub name: Name,
    pub identifier: Identifier,
    pub type_code: TypeCode,
    pub preservation: Preservation,
}

impl Layer for PartitionParts {
    type Layer = DomainLayer;
}

impl ValueObject for PartitionParts {}
