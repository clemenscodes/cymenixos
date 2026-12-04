use crate::type_code::TypeCode;
use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct TypeCodesParts {
    pub data: TypeCode,
    pub efi_system: TypeCode,
    pub bios_boot: Option<TypeCode>,
}

impl Layer for TypeCodesParts {
    type Layer = DomainLayer;
}

impl ValueObject for TypeCodesParts {}
