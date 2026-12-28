use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Change {
    Sameness,
    Alteration,
}

impl Layer for Change {
    type Layer = DomainLayer;
}

impl ValueObject for Change {}
