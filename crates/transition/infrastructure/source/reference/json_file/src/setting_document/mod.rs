use serde::Deserialize;
use serde_json::Value;
use transition_application::reference::setting_record::SettingRecord;
use transition_application::reference::setting_record::parts::SettingRecordParts;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct SettingDocument {
    path: Vec<String>,
    #[serde(rename = "type")]
    type_text: String,
    default: Value,
    required: bool,
}

impl From<SettingDocument> for SettingRecord {
    fn from(document: SettingDocument) -> Self {
        let SettingDocument {
            path,
            type_text,
            default,
            required,
        } = document;
        let default_text = if required {
            None
        } else {
            Some(default.to_string())
        };
        Self::from(SettingRecordParts {
            path,
            type_text,
            default_text,
            required,
        })
    }
}
