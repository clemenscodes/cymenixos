use std::collections::BTreeMap;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct FirmwareParts {
    pub entry_template: String,
    pub flavors: BTreeMap<String, u8>,
    pub list_path: String,
}
