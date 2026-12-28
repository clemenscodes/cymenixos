use transition_application::storage::declaration::volume::Volume;

use crate::declaration_document::tools::ToolsDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct SubpoolRow {
    pub tools: ToolsDocument,
    pub volumes: Vec<Volume>,
}
