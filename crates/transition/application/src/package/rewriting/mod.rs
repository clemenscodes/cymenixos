pub mod reader;

use std::collections::BTreeMap;

use transition_core_package::rewriting;

pub const REWRITING_REVISION: u32 = rewriting::REWRITING_REVISION;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ReferenceRewriting {
    rewriting: rewriting::ReferenceRewriting,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ReferenceRewritingParts {
    pub store_directory: String,
    pub hierarchy_directory: String,
    pub replacements: BTreeMap<String, String>,
}

impl From<ReferenceRewritingParts> for ReferenceRewriting {
    fn from(parts: ReferenceRewritingParts) -> Self {
        let ReferenceRewritingParts {
            store_directory,
            hierarchy_directory,
            replacements,
        } = parts;
        let core_parts = rewriting::ReferenceRewritingParts {
            store_directory,
            hierarchy_directory,
            replacements,
        };
        let rewriting = rewriting::ReferenceRewriting::from(core_parts);
        Self { rewriting }
    }
}

impl ReferenceRewriting {
    #[must_use]
    pub fn rewritten_text(&self, text: &str) -> String {
        self.rewriting.rewritten_text(text)
    }

    #[must_use]
    pub fn rewritten_bytes(&self, data: &[u8]) -> Vec<u8> {
        self.rewriting.rewritten_bytes(data)
    }

    pub fn rewrite_before(&self, data: &mut [u8], limit: usize) {
        self.rewriting.rewrite_before(data, limit);
    }

    #[must_use]
    pub fn reference_extent(&self) -> usize {
        self.rewriting.reference_extent()
    }
}
