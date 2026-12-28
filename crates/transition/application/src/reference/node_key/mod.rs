use transition_core_reference::node_key;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct NodeKey {
    node_key: node_key::NodeKey,
}

impl From<&str> for NodeKey {
    fn from(text: &str) -> Self {
        let node_key = node_key::NodeKey::from(text);
        Self { node_key }
    }
}

impl NodeKey {
    #[must_use]
    pub fn text(&self) -> &str {
        self.node_key.text()
    }
}

impl From<NodeKey> for node_key::NodeKey {
    fn from(value: NodeKey) -> Self {
        value.node_key
    }
}

impl From<node_key::NodeKey> for NodeKey {
    fn from(node_key: node_key::NodeKey) -> Self {
        Self { node_key }
    }
}
