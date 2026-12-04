use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;
#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct DecimalParts<'text> {
    pub digits: &'text str,
    pub notation: &'text str,
}

impl Layer for DecimalParts<'_> {
    type Layer = DomainLayer;
}

impl ValueObject for DecimalParts<'_> {}
