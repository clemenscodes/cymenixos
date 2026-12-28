pub mod node_visitor;

use serde::Deserialize;
use serde::Deserializer;

use crate::document_entry::DocumentEntry;
use node_visitor::NodeVisitor;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum DocumentNode {
    Map { entries: Vec<DocumentEntry> },
    List { items: Vec<DocumentNode> },
    Leaf { text: String },
}

impl<'document> Deserialize<'document> for DocumentNode {
    fn deserialize<D: Deserializer<'document>>(deserializer: D) -> Result<Self, D::Error> {
        deserializer.deserialize_any(NodeVisitor)
    }
}

impl DocumentNode {
    #[must_use]
    pub fn maybe_child(&self, key: &str) -> Option<&Self> {
        match self {
            Self::Map { entries } => entries
                .iter()
                .find(|entry| entry.key() == key)
                .map(DocumentEntry::node),
            Self::List { .. } | Self::Leaf { .. } => None,
        }
    }

    #[must_use]
    pub fn maybe_text(&self) -> Option<&str> {
        match self {
            Self::Leaf { text } => Some(text),
            Self::Map { .. } | Self::List { .. } => None,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn keys(node: &DocumentNode) -> Vec<String> {
        match node {
            DocumentNode::Map { entries } => {
                entries.iter().map(|entry| entry.key().to_owned()).collect()
            }
            DocumentNode::List { .. } | DocumentNode::Leaf { .. } => Vec::new(),
        }
    }

    #[test]
    fn a_map_retains_the_order_of_its_keys() {
        let content = r#"{"zebra":"z","alpha":"a","mule":"m"}"#;

        let node: Result<DocumentNode, String> =
            serde_json::from_str(content).map_err(|error| error.to_string());

        assert_eq!(
            node.map(|parsed| keys(&parsed)),
            Ok(vec![
                "zebra".to_owned(),
                "alpha".to_owned(),
                "mule".to_owned()
            ])
        );
    }

    #[test]
    fn a_truth_value_is_the_text_sops_digests() {
        let content = r#"{"switch":true}"#;

        let node: Result<DocumentNode, String> =
            serde_json::from_str(content).map_err(|error| error.to_string());

        let text = node.map(|parsed| {
            parsed
                .maybe_child("switch")
                .and_then(DocumentNode::maybe_text)
                .map(str::to_owned)
        });
        assert_eq!(text, Ok(Some("True".to_owned())));
    }

    #[test]
    fn a_number_is_its_decimal_text() {
        let content = r#"{"count":7}"#;

        let node: Result<DocumentNode, String> =
            serde_json::from_str(content).map_err(|error| error.to_string());

        let text = node.map(|parsed| {
            parsed
                .maybe_child("count")
                .and_then(DocumentNode::maybe_text)
                .map(str::to_owned)
        });
        assert_eq!(text, Ok(Some("7".to_owned())));
    }

    #[test]
    fn a_key_twice_is_refused() {
        let content = r#"{"key":"a","key":"b"}"#;

        let node: Result<DocumentNode, String> =
            serde_json::from_str(content).map_err(|error| error.to_string());

        assert!(node.is_err());
    }
}
