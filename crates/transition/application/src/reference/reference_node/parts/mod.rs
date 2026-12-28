use crate::reference::reference_adapter::ReferenceAdapter;
use crate::reference::reference_instance::ReferenceInstance;
use crate::reference::setting_record::SettingRecord;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ReferenceNodeParts {
    pub key: String,
    pub variant: String,
    pub cardinality: Option<String>,
    pub cost: Option<String>,
    pub description: Option<String>,
    pub settings: Vec<SettingRecord>,
    pub collection: Vec<SettingRecord>,
    pub adapters: Vec<ReferenceAdapter>,
    pub instances: Vec<ReferenceInstance>,
}
