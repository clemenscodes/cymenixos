use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::file_system::FileSystem;
use crate::layer_name::LayerName;
use crate::opening::Opening;
use crate::partition_number::PartitionNumber;
use crate::subpool::Subpool;
use crate::tool::Tool;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PartitionLayerParts {
    pub name: LayerName,
    pub number: PartitionNumber,
    pub opening: Option<Opening>,
    pub subpool: Option<Subpool>,
    pub file_system: Option<FileSystem>,
    pub shrinkage: Option<Tool>,
}

impl Layer for PartitionLayerParts {
    type Layer = DomainLayer;
}

impl ValueObject for PartitionLayerParts {}
