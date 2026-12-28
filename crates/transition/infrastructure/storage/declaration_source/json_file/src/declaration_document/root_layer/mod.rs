use serde::Deserialize;
use transition_application::storage::declaration::layer_name::LayerName;
use transition_application::storage::declaration::root_layer::RootLayer;
use transition_application::storage::declaration::root_layer::parts::RootLayerParts;
use transition_application::storage::declaration::tools::Tools;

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
