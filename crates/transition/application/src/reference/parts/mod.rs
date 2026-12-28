use crate::reference::reference_node::ReferenceNode;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ReferenceParts {
    pub nodes: Vec<ReferenceNode>,
}
