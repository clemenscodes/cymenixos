use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;
use transition_core_storage_size::size::Size;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Preservation {
    Creation { size: Size },
    Foreign,
}

impl Layer for Preservation {
    type Layer = DomainLayer;
}

impl ValueObject for Preservation {}
