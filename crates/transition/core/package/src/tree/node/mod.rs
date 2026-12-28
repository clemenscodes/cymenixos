pub mod kind;

use alloc::string::String;

use crate::tree::node::kind::NodeKind;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct TreeNode {
    path: String,
    kind: NodeKind,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct TreeNodeParts {
    pub path: String,
    pub kind: NodeKind,
}

impl From<TreeNodeParts> for TreeNode {
    fn from(parts: TreeNodeParts) -> Self {
        let TreeNodeParts { path, kind } = parts;
        Self { path, kind }
    }
}

impl TreeNode {
    #[must_use]
    pub fn path(&self) -> &str {
        &self.path
    }

    #[must_use]
    pub fn kind(&self) -> &NodeKind {
        &self.kind
    }
}
