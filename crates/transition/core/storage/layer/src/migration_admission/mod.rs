use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum MigrationAdmission {
    Acceptance,
    Refusal,
}

impl Layer for MigrationAdmission {
    type Layer = DomainLayer;
}

impl ValueObject for MigrationAdmission {}
