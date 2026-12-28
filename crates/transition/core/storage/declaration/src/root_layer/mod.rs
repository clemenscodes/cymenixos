pub mod parts;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::layer_name::LayerName;
use crate::tools::Tools;
use parts::RootLayerParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct RootLayer {
    name: LayerName,
    tools: Tools,
}

impl Layer for RootLayer {
    type Layer = DomainLayer;
}

impl ValueObject for RootLayer {}

impl From<RootLayerParts> for RootLayer {
    fn from(parts: RootLayerParts) -> Self {
        let RootLayerParts { name, tools } = parts;
        Self { name, tools }
    }
}

impl RootLayer {
    #[must_use]
    pub fn name(&self) -> &LayerName {
        &self.name
    }

    #[must_use]
    pub fn tools(&self) -> &Tools {
        &self.tools
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_root_layer_retains_its_name() {
        let parts = RootLayerParts {
            name: LayerName::from("swap"),
            tools: crate::tools::Tools::from(crate::tools::parts::ToolsParts {
                probe: None,
                creation: None,
                growth: None,
                migration: None,
                shrinkage: None,
                mount: None,
                opening: None,
                closing: None,
            }),
        };

        let root_layer = RootLayer::from(parts);

        assert_eq!(root_layer.name(), &LayerName::from("swap"));
    }
}
