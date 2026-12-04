use serde::Deserialize;
use transition_core_storage_declaration::key_source::KeySource;
use transition_core_storage_declaration::overhead::Overhead;
use transition_core_storage_declaration::tools::Tools;
use transition_core_storage_declaration::unlocking::Unlocking;
use transition_core_storage_declaration::unlocking::parts::UnlockingParts;

use crate::declaration_document::tools::ToolsDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct UnlockingDocument {
    tools: ToolsDocument,
    key_source: Option<String>,
    overhead: u64,
}

impl From<UnlockingDocument> for Unlocking {
    fn from(document: UnlockingDocument) -> Self {
        let UnlockingDocument {
            tools,
            key_source,
            overhead,
        } = document;
        let parts = UnlockingParts {
            tools: Tools::from(tools),
            key_source: key_source.map(KeySource::from),
            overhead: Overhead::from(overhead),
        };
        Self::from(parts)
    }
}
