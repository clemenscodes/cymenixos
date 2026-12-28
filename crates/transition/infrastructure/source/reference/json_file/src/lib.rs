mod adapter_document;
mod error;
mod instance_document;
mod node_document;
mod origin_document;
mod setting_document;
mod value_document;

use std::fs;

use transition_application::port::source::reference;
use transition_application::reference::Reference;
use transition_application::reference::parts::ReferenceParts;

pub use error::Error;
use error::parts::ErrorParts;
use node_document::NodeDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct ReferenceSource;

impl From<()> for ReferenceSource {
    fn from((): ()) -> Self {
        Self
    }
}

const REFERENCE_EXTENSION: &str = ".json";

fn reference_error(path: &str, description: &impl ToString) -> Error {
    let description = description.to_string();
    Error::from(ErrorParts {
        path: path.to_owned(),
        description,
    })
}

fn try_decode_reference(text: &str) -> Result<Reference, serde_json::Error> {
    let documents: Vec<NodeDocument> = serde_json::from_str(text)?;
    let nodes = documents.into_iter().map(Into::into).collect();
    Ok(Reference::from(ReferenceParts { nodes }))
}

impl reference::ReferenceSource for ReferenceSource {
    type Error = Error;

    fn try_read_reference(&self, path: &str) -> Result<Reference, Self::Error> {
        let path = &format!("{path}{REFERENCE_EXTENSION}");
        let text = fs::read_to_string(path).map_err(|source| reference_error(path, &source))?;
        try_decode_reference(&text).map_err(|source| reference_error(path, &source))
    }
}

#[cfg(test)]
mod tests {
    use transition_application::reference::node_key::NodeKey;
    use transition_application::reference::reference_instance::ReferenceInstance;
    use transition_application::reference::reference_node::ReferenceNode;
    use transition_application::reference::setting_value::SettingValue;
    use transition_application::reference::value_origin::ValueOrigin;

    use super::*;

    const RECORD: &str = r#"[
      {
        "key": "flavors.(flavor).session.shell",
        "path": ["flavors", "(flavor)", "session", "shell"],
        "variant": "port",
        "cardinality": "one",
        "cost": "activation",
        "description": "The shell.",
        "settings": [],
        "collection": [],
        "adapters": [
          {
            "name": "zsh",
            "description": "Zsh.",
            "settings": [
              {"path": ["history_size"], "type": "integer", "default": 10000, "required": false}
            ],
            "dependencies": ["flavors.(flavor).session.shell.prompt"],
            "realizations": ["home"]
          }
        ],
        "instances": [
          {
            "entry_names": {"flavor": "desktop"},
            "adapter": "zsh",
            "values": [
              {"path": ["history_size"], "owner": "adapter", "value": 50000, "origin": "configuration"}
            ]
          }
        ]
      }
    ]"#;

    #[test]
    fn a_record_becomes_a_reference_with_its_node_adapter_and_values() {
        let reference = try_decode_reference(RECORD);

        let requested = NodeKey::from("flavors.desktop.session.shell");
        let node = reference
            .as_ref()
            .map_err(ToString::to_string)
            .map(|reference| reference.maybe_node(&requested).cloned());
        let adapter_name = node.as_ref().map(|maybe_node| {
            maybe_node
                .as_ref()
                .and_then(|node| node.maybe_adapter("zsh"))
                .map(|adapter| adapter.name().to_owned())
        });
        let values: Result<Vec<SettingValue>, &String> = node.as_ref().map(|maybe_node| {
            maybe_node
                .iter()
                .flat_map(ReferenceNode::instances)
                .flat_map(ReferenceInstance::values)
                .cloned()
                .collect()
        });
        let value_texts = values.as_ref().map(|values| {
            values
                .iter()
                .map(|value| value.value_text().to_owned())
                .collect::<Vec<String>>()
        });
        let origins = values.as_ref().map(|values| {
            values
                .iter()
                .map(SettingValue::origin)
                .collect::<Vec<ValueOrigin>>()
        });
        let zsh = "zsh".to_owned();
        let value_text = "50000".to_owned();
        assert_eq!(adapter_name.map_err(Clone::clone), Ok(Some(zsh)));
        assert_eq!(value_texts.map_err(Clone::clone), Ok(vec![value_text]));
        assert_eq!(
            origins.map_err(Clone::clone),
            Ok(vec![ValueOrigin::Configuration])
        );
    }

    #[test]
    fn a_default_of_a_setting_stays_the_text_of_its_json() {
        let reference = try_decode_reference(RECORD);

        let default_text = reference
            .map_err(|error| error.to_string())
            .map(|reference| {
                reference
                    .nodes()
                    .iter()
                    .flat_map(ReferenceNode::adapters)
                    .flat_map(|adapter| adapter.settings().to_vec())
                    .map(|setting| setting.maybe_default_text().map(str::to_owned))
                    .collect::<Vec<Option<String>>>()
            });
        assert_eq!(default_text, Ok(vec![Some("10000".to_owned())]));
    }
}
