use crate::declaration_document::tools::ToolsDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct VolumeHead {
    pub parent_position: usize,
    pub name: String,
    pub device: String,
    pub tools: ToolsDocument,
}
