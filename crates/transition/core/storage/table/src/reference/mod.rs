use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;
#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub enum Reference {
    #[default]
    Identifier,
    Label,
}

impl Layer for Reference {
    type Layer = DomainLayer;
}

impl ValueObject for Reference {}
