use crate::storage::declaration::container::Container;
use crate::storage::declaration::layer_name::LayerName;
use crate::storage::declaration::partition_index::PartitionIndex;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PartitionLayerParts {
    pub name: LayerName,
    pub index: PartitionIndex,
    pub container: Container,
}
