use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

use crate::designation::Designation;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Limit {
    Unbounded,
    Bounded {
        sector_count: u64,
        alternative: Designation,
    },
}

impl Layer for Limit {
    type Layer = DomainLayer;
}

impl ValueObject for Limit {}
