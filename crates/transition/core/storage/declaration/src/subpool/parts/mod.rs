use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::tools::Tools;
use crate::volume::Volume;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SubpoolParts {
    pub tools: Tools,
    pub volumes: Vec<Volume>,
}

impl Layer for SubpoolParts {
    type Layer = DomainLayer;
}

impl ValueObject for SubpoolParts {}
