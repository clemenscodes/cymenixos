use std::collections::BTreeMap;

use crate::reference::setting_value::SettingValue;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ReferenceInstanceParts {
    pub entry_names: BTreeMap<String, String>,
    pub adapter: Option<String>,
    pub values: Vec<SettingValue>,
}
