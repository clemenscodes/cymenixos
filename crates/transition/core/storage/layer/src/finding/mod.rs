use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Finding {
    Presence,
    Absence,
    Incompleteness,
    Migration,
    Contradiction,
}

impl Layer for Finding {
    type Layer = DomainLayer;
}

impl ValueObject for Finding {}
