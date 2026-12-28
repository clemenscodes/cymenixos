pub mod parts;

use crate::reference::value_origin::ValueOrigin;
use parts::SettingValueParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SettingValue {
    path: Vec<String>,
    owner: String,
    value_text: String,
    origin: ValueOrigin,
}

impl From<SettingValueParts> for SettingValue {
    fn from(parts: SettingValueParts) -> Self {
        let SettingValueParts {
            path,
            owner,
            value_text,
            origin,
        } = parts;
        Self {
            path,
            owner,
            value_text,
            origin,
        }
    }
}

impl SettingValue {
    #[must_use]
    pub fn path(&self) -> &[String] {
        &self.path
    }

    #[must_use]
    pub fn owner(&self) -> &str {
        &self.owner
    }

    #[must_use]
    pub fn value_text(&self) -> &str {
        &self.value_text
    }

    #[must_use]
    pub fn origin(&self) -> ValueOrigin {
        self.origin
    }
}
