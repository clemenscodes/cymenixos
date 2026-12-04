mod volume;

use serde::Deserialize;
use transition_core_storage_declaration::subpool::Subpool;
use transition_core_storage_declaration::subpool::parts::SubpoolParts;
use transition_core_storage_declaration::tools::Tools;
use transition_core_storage_declaration::volume::Volume;

use crate::declaration_document::tools::ToolsDocument;
use volume::VolumeDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct SubpoolDocument {
    tools: ToolsDocument,
    volumes: Vec<VolumeDocument>,
}

impl From<SubpoolDocument> for Subpool {
    fn from(document: SubpoolDocument) -> Self {
        let SubpoolDocument {
            tools,
            volumes: volume_documents,
        } = document;
        let volumes = volume_documents.into_iter().map(Volume::from).collect();
        let parts = SubpoolParts {
            tools: Tools::from(tools),
            volumes,
        };
        Self::from(parts)
    }
}
