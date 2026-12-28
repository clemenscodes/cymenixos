use crate::declaration_document::pool::partition_layer::container::ContainerDocument;
use crate::declaration_document::tools::ToolsDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct VolumeDocumentParts {
    pub name: String,
    pub device: String,
    pub tools: ToolsDocument,
    pub container: ContainerDocument,
}
