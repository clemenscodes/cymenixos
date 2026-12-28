use serde::Deserialize;
use serde_json::Value;
use transition_application::reference::setting_value::SettingValue;
use transition_application::reference::setting_value::parts::SettingValueParts;

use crate::origin_document::OriginDocument;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct ValueDocument {
    path: Vec<String>,
    owner: String,
    value: Value,
    origin: OriginDocument,
}

impl From<ValueDocument> for SettingValue {
    fn from(document: ValueDocument) -> Self {
        let ValueDocument {
            path,
            owner,
            value,
            origin,
        } = document;
        let value_text = value.to_string();
        let value_origin = origin.into();
        Self::from(SettingValueParts {
            path,
            owner,
            value_text,
            origin: value_origin,
        })
    }
}
