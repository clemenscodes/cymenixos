use serde::Deserialize;
use transition_core_storage_declaration::layer_name::LayerName;
use transition_core_storage_declaration::root_layer::RootLayer;
use transition_core_storage_declaration::root_layer::parts::RootLayerParts;
use transition_core_storage_declaration::tools::Tools;

use crate::declaration_document::tools::ToolsDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct RootLayerDocument {
    name: String,
    tools: ToolsDocument,
}

impl From<RootLayerDocument> for RootLayer {
    fn from(document: RootLayerDocument) -> Self {
        let RootLayerDocument { name, tools } = document;
        let parts = RootLayerParts {
            name: LayerName::from(name),
            tools: Tools::from(tools),
        };
        Self::from(parts)
    }
}
