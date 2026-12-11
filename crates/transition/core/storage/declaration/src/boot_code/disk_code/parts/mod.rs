use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::layer_name::LayerName;
use crate::pool_name::PoolName;
use crate::tool::Tool;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DiskCodeParts {
    pub tool: Tool,
    pub pool: PoolName,
    pub partition: Option<LayerName>,
}

impl Layer for DiskCodeParts {
    type Layer = DomainLayer;
}

impl ValueObject for DiskCodeParts {}
