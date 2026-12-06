pub mod parts;

use crate::key_resolution::KeyResolution;
use crate::node_key::NodeKey;
use crate::reference_node::ReferenceNode;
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
        self.nodes
            .iter()
            .find(|node| KeyResolution::matches(node.key(), requested))
    }

    #[must_use]
    pub fn closest_key(&self, requested: &NodeKey) -> &str {
        let mut closest_key = "";
        let mut closest_length = 0;
        for node in &self.nodes {
            let length = KeyResolution::shared_length(node.key(), requested);
            if closest_key.is_empty() || length > closest_length {
                closest_key = node.key();
                closest_length = length;
            }
        }
        closest_key
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::reference_node::parts::ReferenceNodeParts;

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
