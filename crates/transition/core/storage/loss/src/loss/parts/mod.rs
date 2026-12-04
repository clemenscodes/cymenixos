use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;
use transition_core_storage_declaration::serial::Serial;

use crate::content::Content;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct LossParts {
    pub serial: Serial,
    pub contents: Vec<Content>,
}

impl Layer for LossParts {
    type Layer = DomainLayer;
}

impl ValueObject for LossParts {}
