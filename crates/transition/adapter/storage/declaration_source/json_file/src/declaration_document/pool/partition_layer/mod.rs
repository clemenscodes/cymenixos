mod opening;
mod subpool;

use serde::Deserialize;
use transition_core_storage_declaration::file_system::FileSystem;
use transition_core_storage_declaration::layer_name::LayerName;
use transition_core_storage_declaration::opening::Opening;
use transition_core_storage_declaration::partition_layer::PartitionLayer;
use transition_core_storage_declaration::partition_layer::parts::PartitionLayerParts;
use transition_core_storage_declaration::partition_number::PartitionNumber;
use transition_core_storage_declaration::subpool::Subpool;
use transition_core_storage_declaration::tool::Tool;

use crate::declaration_document::file_system::FileSystemDocument;
use opening::OpeningDocument;
use subpool::SubpoolDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct PartitionLayerDocument {
    name: String,
    number: u64,
    #[serde(default)]
    openings: Vec<OpeningDocument>,
    subpool: Option<SubpoolDocument>,
    file_system: Option<FileSystemDocument>,
    shrinkage: Option<String>,
}

impl From<PartitionLayerDocument> for PartitionLayer {
    fn from(document: PartitionLayerDocument) -> Self {
        let PartitionLayerDocument {
            name,
            number,
            openings,
            subpool,
            file_system,
            shrinkage,
        } = document;
        let parts = PartitionLayerParts {
            name: LayerName::from(name),
            number: PartitionNumber::from(number),
            openings: openings.into_iter().map(Opening::from).collect(),
            subpool: subpool.map(Subpool::from),
            file_system: file_system.map(FileSystem::from),
            shrinkage: shrinkage.map(Tool::from),
        };
        Self::from(parts)
    }
}
