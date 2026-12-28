pub mod node_key;
pub mod parts;
pub mod reference_adapter;
pub mod reference_instance;
pub mod reference_node;
pub mod setting_record;
pub mod setting_value;
pub mod value_origin;

use transition_core_reference::key_resolution::KeyResolution;

use crate::reference::node_key::NodeKey;
use crate::reference::reference_node::ReferenceNode;
use parts::ReferenceParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Reference {
    nodes: Vec<ReferenceNode>,
}

impl From<ReferenceParts> for Reference {
    fn from(parts: ReferenceParts) -> Self {
        let ReferenceParts { nodes } = parts;
        Self { nodes }
    }
}

impl Reference {
    #[must_use]
    pub fn nodes(&self) -> &[ReferenceNode] {
        &self.nodes
    }

    #[must_use]
    pub fn maybe_node(&self, requested: &NodeKey) -> Option<&ReferenceNode> {
        let requested_key = requested.clone().into();
        self.nodes
            .iter()
            .find(|node| KeyResolution::matches(node.key(), &requested_key))
    }

    #[must_use]
    pub fn closest_key(&self, requested: &NodeKey) -> &str {
        let node_keys: Vec<&str> = self.nodes.iter().map(ReferenceNode::key).collect();
        KeyResolution::closest_key(&node_keys, &requested.clone().into())
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::reference::reference_node::parts::ReferenceNodeParts;

    fn node(key: &str) -> ReferenceNode {
        ReferenceNode::from(ReferenceNodeParts {
            key: key.to_owned(),
            variant: "port".to_owned(),
            cardinality: None,
            cost: None,
            description: None,
            settings: Vec::new(),
            collection: Vec::new(),
            adapters: Vec::new(),
            instances: Vec::new(),
        })
    }

    fn reference() -> Reference {
        Reference::from(ReferenceParts {
            nodes: vec![
                node("system"),
                node("flavors.(flavor)"),
                node("flavors.(flavor).session"),
                node("flavors.(flavor).session.shell"),
            ],
        })
    }

    #[test]
    fn a_key_with_names_finds_the_node_of_its_placeholders() {
        let reference = reference();
        let requested = NodeKey::from("flavors.desktop.session.shell");

        let key = reference.maybe_node(&requested).map(ReferenceNode::key);

        assert_eq!(key, Some("flavors.(flavor).session.shell"));
    }

    #[test]
    fn an_unknown_key_finds_no_node() {
        let reference = reference();
        let requested = NodeKey::from("flavors.desktop.foo");

        let presence = reference.maybe_node(&requested).is_some();

        assert!(!presence);
    }

    #[test]
    fn the_closest_key_is_the_first_node_that_shares_the_most_leading_segments() {
        let reference = reference();
        let requested = NodeKey::from("flavors.desktop.foo");

        let key = reference.closest_key(&requested);

        assert_eq!(key, "flavors.(flavor)");
    }
}
