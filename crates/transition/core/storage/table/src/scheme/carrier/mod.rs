use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Carrier {
    Table,
    Disk,
}

impl Layer for Carrier {
    type Layer = DomainLayer;
}

impl ValueObject for Carrier {}
