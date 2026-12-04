use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Action {
    Inaction,
    Probe,
    Creation,
    Completion,
    Growth,
    Migration,
    Overwrite,
}

impl Layer for Action {
    type Layer = DomainLayer;
}

impl ValueObject for Action {}
