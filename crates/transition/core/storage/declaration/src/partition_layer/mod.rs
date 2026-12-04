pub mod parts;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::file_system::FileSystem;
use crate::layer_name::LayerName;
use crate::opening::Opening;
use crate::partition_number::PartitionNumber;
use crate::subpool::Subpool;
use crate::tool::Tool;
use parts::PartitionLayerParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PartitionLayer {
    name: LayerName,
    number: PartitionNumber,
    opening: Option<Opening>,
    subpool: Option<Subpool>,
    file_system: Option<FileSystem>,
    shrinkage: Option<Tool>,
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
            opening,
            subpool,
            file_system,
            shrinkage,
        } = parts;
        Self {
            name,
            number,
            opening,
            subpool,
            file_system,
            shrinkage,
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
    pub fn maybe_opening(&self) -> Option<&Opening> {
        self.opening.as_ref()
    }

    #[must_use]
    pub fn maybe_subpool(&self) -> Option<&Subpool> {
        self.subpool.as_ref()
    }

    #[must_use]
    pub fn maybe_file_system(&self) -> Option<&FileSystem> {
        self.file_system.as_ref()
    }

    #[must_use]
    pub fn maybe_shrinkage(&self) -> Option<&Tool> {
        self.shrinkage.as_ref()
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
            opening: None,
            subpool: None,
            file_system: None,
            shrinkage: None,
        };

        let layer = PartitionLayer::from(parts);

        assert_eq!(layer.name(), &LayerName::from("vault"));
        assert_eq!(layer.number(), PartitionNumber::from(2));
        assert_eq!(layer.maybe_opening(), None);
    }
}
