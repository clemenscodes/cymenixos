use crate::declaration_document::pool::partition_layer::container::subpool::volume::VolumeDocument;
use crate::declaration_document::tools::ToolsDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct SubpoolDocumentParts {
    pub tools: ToolsDocument,
    pub volumes: Vec<VolumeDocument>,
}
