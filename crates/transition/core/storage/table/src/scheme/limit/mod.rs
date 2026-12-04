use crate::designation::Designation;
use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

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
