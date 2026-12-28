use core::fmt;

use transition_core_storage_inventory::node;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Node {
    node: node::Node,
}

impl From<&str> for Node {
    fn from(text: &str) -> Self {
        let node = node::Node::from(text);
        Self { node }
    }
}

impl fmt::Display for Node {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.node.fmt(formatter)
    }
}

impl From<Node> for node::Node {
    fn from(value: Node) -> Self {
        value.node
    }
}

impl From<node::Node> for Node {
    fn from(node: node::Node) -> Self {
        Self { node }
    }
}
