use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

use crate::settlement::Settlement;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Approach {
    Probe,
    Conclusion { settlement: Settlement },
}

impl Layer for Approach {
    type Layer = DomainLayer;
}

impl ValueObject for Approach {}
