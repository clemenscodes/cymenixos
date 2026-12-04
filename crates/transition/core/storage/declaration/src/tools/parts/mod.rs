use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::tool::Tool;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ToolsParts {
    pub probe: Option<Tool>,
    pub creation: Option<Tool>,
    pub growth: Option<Tool>,
    pub migration: Option<Tool>,
    pub shrinkage: Option<Tool>,
    pub mount: Option<Tool>,
    pub opening: Option<Tool>,
    pub closing: Option<Tool>,
}

impl Layer for ToolsParts {
    type Layer = DomainLayer;
}

impl ValueObject for ToolsParts {}
