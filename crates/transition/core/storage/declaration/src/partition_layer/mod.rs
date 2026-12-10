pub mod parts;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::container::Container;
use crate::layer_name::LayerName;
use crate::partition_number::PartitionNumber;
use parts::PartitionLayerParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PartitionLayer {
    name: LayerName,
    number: PartitionNumber,
    container: Container,
}

impl Layer for PartitionLayer {
    type Layer = DomainLayer;
}

impl ValueObject for PartitionLayer {}

impl From<PartitionLayerParts> for PartitionLayer {
    fn from(parts: PartitionLayerParts) -> Self {
        let PartitionLayerParts {
            name,
            number,
            container,
        } = parts;
        Self {
            name,
            number,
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
    pub fn number(&self) -> PartitionNumber {
        self.number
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
    fn a_partition_layer_keeps_its_name_and_its_number_in_the_table() {
        let parts = PartitionLayerParts {
            name: LayerName::from("vault"),
            number: PartitionNumber::from(2),
            container: Container::default(),
        };

        let layer = PartitionLayer::from(parts);

        assert_eq!(layer.name(), &LayerName::from("vault"));
        assert_eq!(layer.number(), PartitionNumber::from(2));
        assert_eq!(layer.container().openings(), &[]);
    }
}
