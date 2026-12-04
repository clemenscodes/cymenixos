use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::layer_name::LayerName;
use crate::tools::Tools;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct RootLayerParts {
    pub name: LayerName,
    pub tools: Tools,
}

impl Layer for RootLayerParts {
    type Layer = DomainLayer;
}

impl ValueObject for RootLayerParts {}
