use core::fmt;

use serde::de::Error as _;
use serde::de::MapAccess;
use serde::de::SeqAccess;
use serde::de::Visitor;

use crate::document_entry::DocumentEntry;
use crate::document_entry::parts::DocumentEntryParts;
use crate::document_node::DocumentNode;

const TRUE_TEXT: &str = "True";
const FALSE_TEXT: &str = "False";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct NodeVisitor;

fn leaf(text: String) -> DocumentNode {
    DocumentNode::Leaf { text }
}

impl<'document> Visitor<'document> for NodeVisitor {
    type Value = DocumentNode;

    fn expecting(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(
            formatter,
            "a map, a list, a text, a number or a truth value"
        )
    }

    fn visit_bool<E: serde::de::Error>(self, value: bool) -> Result<Self::Value, E> {
        let text = if value { TRUE_TEXT } else { FALSE_TEXT };
        Ok(leaf(text.to_owned()))
    }

    fn visit_i64<E: serde::de::Error>(self, value: i64) -> Result<Self::Value, E> {
        Ok(leaf(value.to_string()))
    }

    fn visit_u64<E: serde::de::Error>(self, value: u64) -> Result<Self::Value, E> {
        Ok(leaf(value.to_string()))
    }

    fn visit_f64<E: serde::de::Error>(self, value: f64) -> Result<Self::Value, E> {
        Ok(leaf(value.to_string()))
    }

    fn visit_str<E: serde::de::Error>(self, value: &str) -> Result<Self::Value, E> {
        Ok(leaf(value.to_owned()))
    }

    fn visit_string<E: serde::de::Error>(self, value: String) -> Result<Self::Value, E> {
        Ok(leaf(value))
    }

    fn visit_unit<E: serde::de::Error>(self) -> Result<Self::Value, E> {
        Err(E::custom("a value null, which sops never seals"))
    }

    fn visit_seq<A: SeqAccess<'document>>(self, mut access: A) -> Result<Self::Value, A::Error> {
        let mut items = Vec::new();
        while let Some(item) = access.next_element::<DocumentNode>()? {
            items.push(item);
        }
        Ok(DocumentNode::List { items })
    }

    fn visit_map<A: MapAccess<'document>>(self, mut access: A) -> Result<Self::Value, A::Error> {
        let mut entries = Vec::new();
        while let Some(key) = access.next_key::<String>()? {
            let node = access.next_value::<DocumentNode>()?;
            if entries
                .iter()
                .any(|entry: &DocumentEntry| entry.key() == key)
            {
                return Err(A::Error::custom(format!("the key {key} twice")));
            }
            entries.push(DocumentEntry::from(DocumentEntryParts { key, node }));
        }
        Ok(DocumentNode::Map { entries })
    }
}
