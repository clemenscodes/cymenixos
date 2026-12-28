pub mod parts;

use parts::SettingRecordParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SettingRecord {
    path: Vec<String>,
    type_text: String,
    default_text: Option<String>,
    required: bool,
}

impl From<SettingRecordParts> for SettingRecord {
    fn from(parts: SettingRecordParts) -> Self {
        let SettingRecordParts {
            path,
            type_text,
            default_text,
            required,
        } = parts;
        Self {
            path,
            type_text,
            default_text,
            required,
        }
    }
}

impl SettingRecord {
    #[must_use]
    pub fn path(&self) -> &[String] {
        &self.path
    }

    #[must_use]
    pub fn type_text(&self) -> &str {
        &self.type_text
    }

    #[must_use]
    pub fn maybe_default_text(&self) -> Option<&str> {
        self.default_text.as_deref()
    }

    #[must_use]
    pub fn required(&self) -> bool {
        self.required
    }
}
