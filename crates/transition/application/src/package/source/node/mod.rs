pub mod kind;

use crate::package::source::node::kind::SourceKind;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SourceNode {
    path: String,
    kind: SourceKind,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SourceNodeParts {
    pub path: String,
    pub kind: SourceKind,
}

impl From<SourceNodeParts> for SourceNode {
    fn from(parts: SourceNodeParts) -> Self {
        let SourceNodeParts { path, kind } = parts;
        Self { path, kind }
    }
}

impl SourceNode {
    #[must_use]
    pub fn path(&self) -> &str {
        &self.path
    }

    #[must_use]
    pub fn kind(&self) -> &SourceKind {
        &self.kind
    }
}
