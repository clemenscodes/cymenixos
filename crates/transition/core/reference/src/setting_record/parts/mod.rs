#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SettingRecordParts {
    pub path: Vec<String>,
    pub type_text: String,
    pub default_text: Option<String>,
    pub required: bool,
}
