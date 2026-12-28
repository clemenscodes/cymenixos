pub mod parts;

use crate::storage::declaration::container::Container;
use crate::storage::declaration::layer_name::LayerName;
use crate::storage::declaration::partition_index::PartitionIndex;
use parts::PartitionLayerParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PartitionLayer {
    name: LayerName,
    index: PartitionIndex,
    container: Container,
}

impl From<PartitionLayerParts> for PartitionLayer {
    fn from(parts: PartitionLayerParts) -> Self {
        let PartitionLayerParts {
            name,
            index,
            container,
        } = parts;
        Self {
            name,
            index,
            container,
        }
    }
}

impl PartitionLayer {
    #[must_use]
    pub fn name(&self) -> &LayerName {
        &self.name
    }

    #[must_use]
    pub fn index(&self) -> PartitionIndex {
        self.index
    }

    #[must_use]
    pub fn container(&self) -> &Container {
        &self.container
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_partition_layer_retains_its_name_and_its_number_in_the_table() {
        let parts = PartitionLayerParts {
            name: LayerName::from("vault"),
            index: PartitionIndex::from(2),
            container: Container::default(),
        };

        let layer = PartitionLayer::from(parts);

        assert_eq!(layer.name(), &LayerName::from("vault"));
        assert_eq!(layer.index(), PartitionIndex::from(2));
        assert_eq!(layer.container().openings(), &[]);
    }
}
