use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Reachability {
    Reachable,
    Unreachable,
}

impl Layer for Reachability {
    type Layer = DomainLayer;
}

impl ValueObject for Reachability {}
