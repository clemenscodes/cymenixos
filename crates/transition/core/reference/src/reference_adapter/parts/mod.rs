use crate::setting_record::SettingRecord;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ReferenceAdapterParts {
    pub name: String,
    pub description: Option<String>,
    pub settings: Vec<SettingRecord>,
    pub dependencies: Vec<String>,
    pub receivers: Vec<String>,
}
