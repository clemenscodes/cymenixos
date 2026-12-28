pub mod parts;

use std::collections::BTreeMap;

use crate::reference::setting_value::SettingValue;
use parts::ReferenceInstanceParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ReferenceInstance {
    entry_names: BTreeMap<String, String>,
    adapter: Option<String>,
    values: Vec<SettingValue>,
}

impl From<ReferenceInstanceParts> for ReferenceInstance {
    fn from(parts: ReferenceInstanceParts) -> Self {
        let ReferenceInstanceParts {
            entry_names,
            adapter,
            values,
        } = parts;
        Self {
            entry_names,
            adapter,
            values,
        }
    }
}

impl ReferenceInstance {
    #[must_use]
    pub fn entry_names(&self) -> &BTreeMap<String, String> {
        &self.entry_names
    }

    #[must_use]
    pub fn maybe_adapter(&self) -> Option<&str> {
        self.adapter.as_deref()
    }

    #[must_use]
    pub fn values(&self) -> &[SettingValue] {
        &self.values
    }

    #[must_use]
    pub fn selection_presence(&self, names: &BTreeMap<String, String>) -> bool {
        names
            .iter()
            .all(|(placeholder, name)| self.entry_names.get(placeholder) == Some(name))
    }
}
