use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::container::Container;
use crate::layer_name::LayerName;
use crate::partition_number::PartitionNumber;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PartitionLayerParts {
    pub name: LayerName,
    pub number: PartitionNumber,
    pub container: Container,
}

impl Layer for PartitionLayerParts {
    type Layer = DomainLayer;
}

impl ValueObject for PartitionLayerParts {}
