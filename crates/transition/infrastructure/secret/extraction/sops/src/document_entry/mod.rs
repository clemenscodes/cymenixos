pub mod parts;

use crate::document_node::DocumentNode;
use parts::DocumentEntryParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DocumentEntry {
    key: String,
    node: DocumentNode,
}

impl From<DocumentEntryParts> for DocumentEntry {
    fn from(parts: DocumentEntryParts) -> Self {
        let DocumentEntryParts { key, node } = parts;
        Self { key, node }
    }
}

impl DocumentEntry {
    #[must_use]
    pub fn key(&self) -> &str {
        &self.key
    }

    #[must_use]
    pub fn node(&self) -> &DocumentNode {
        &self.node
    }
}
