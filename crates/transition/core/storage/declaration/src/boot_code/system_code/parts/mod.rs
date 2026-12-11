use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::layer_name::LayerName;
use crate::pool_name::PoolName;
use crate::tree_path::TreePath;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SystemCodeParts {
    pub tree: TreePath,
    pub pool: PoolName,
    pub partition: LayerName,
}

impl Layer for SystemCodeParts {
    type Layer = DomainLayer;
}

impl ValueObject for SystemCodeParts {}
