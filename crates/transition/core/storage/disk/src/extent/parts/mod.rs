use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct ExtentParts {
    pub start: u64,
    pub sector_count: u64,
}

impl Layer for ExtentParts {
    type Layer = DomainLayer;
}

impl ValueObject for ExtentParts {}
