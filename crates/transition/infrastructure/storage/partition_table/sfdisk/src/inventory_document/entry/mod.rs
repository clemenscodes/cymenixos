use serde::Deserialize;
use transition_application::storage::disk::extent::Extent;
use transition_application::storage::disk::extent::parts::ExtentParts;
use transition_application::storage::inventory::entry::parts::EntryParts;
use transition_application::storage::inventory::node::Node;
use transition_application::storage::partition::identifier::Identifier;
use transition_application::storage::partition::name::Name;
use transition_application::storage::partition::type_code::TypeCode;

use crate::Error;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
pub struct EntryDocument {
    node: String,
    start: u64,
    size: u64,
    #[serde(rename = "type")]
    type_code: String,
    #[serde(default)]
    uuid: Option<String>,
    #[serde(default)]
    name: Option<String>,
}

impl EntryDocument {
    pub fn try_resolve_position(&self) -> Result<usize, Error> {
        let node = self.node.as_str();
        let stem = node.trim_end_matches(|character: char| character.is_ascii_digit());
        let digits = node.get(stem.len()..).unwrap_or_default();
        digits.parse::<usize>().map_err(|error| Error::Position {
            node: node.to_owned(),
            description: error.to_string(),
        })
    }

    pub fn try_resolve_identifier(&self) -> Result<Identifier, Error> {
        let uuid = self.uuid.as_deref().ok_or_else(|| Error::Identifier {
            node: self.node.clone(),
        })?;
        Ok(Identifier::from(uuid))
    }

    pub fn entry_parts(self, position: usize, identifier: Identifier) -> EntryParts {
        let Self {
            node,
            start,
            size,
            type_code,
            name,
            ..
        } = self;
        let extent_parts = ExtentParts {
            start,
            sector_count: size,
        };
        let node_path = node.as_str();
        let type_code_text = type_code.as_str();
        EntryParts {
            node: Node::from(node_path),
            position,
            extent: Extent::from(extent_parts),
            type_code: TypeCode::from(type_code_text),
            identifier,
            name: name.map(Name::from),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_node_without_a_number_at_its_end_is_an_error() -> Result<(), serde_json::Error> {
        let text = r#"{"node": "/dev/vda", "start": 2048, "size": 2048, "type": "83"}"#;
        let document: EntryDocument = serde_json::from_str(text)?;

        let position = document.try_resolve_position();

        let node = "/dev/vda".to_owned();
        let description = "cannot parse integer from empty string".to_owned();
        assert_eq!(position, Err(Error::Position { node, description }));
        Ok(())
    }
}
