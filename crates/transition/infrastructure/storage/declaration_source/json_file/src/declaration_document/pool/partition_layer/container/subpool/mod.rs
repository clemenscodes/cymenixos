pub mod parts;
pub mod volume;

use serde::Deserialize;

use crate::declaration_document::tools::ToolsDocument;
use parts::SubpoolDocumentParts;
use volume::VolumeDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct SubpoolDocument {
    tools: ToolsDocument,
    volumes: Vec<VolumeDocument>,
}

impl From<SubpoolDocument> for SubpoolDocumentParts {
    fn from(document: SubpoolDocument) -> Self {
        let SubpoolDocument { tools, volumes } = document;
        Self { tools, volumes }
    }
}
