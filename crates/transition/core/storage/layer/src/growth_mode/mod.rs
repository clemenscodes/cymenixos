use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum GrowthMode {
    Absence,
    Deferral,
    Program,
}

impl Layer for GrowthMode {
    type Layer = DomainLayer;
}

impl ValueObject for GrowthMode {}
