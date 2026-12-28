use crate::reference::value_origin::ValueOrigin;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SettingValueParts {
    pub path: Vec<String>,
    pub owner: String,
    pub value_text: String,
    pub origin: ValueOrigin,
}
