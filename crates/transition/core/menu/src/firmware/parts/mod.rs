use alloc::collections::BTreeMap;
use alloc::string::String;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct FirmwareParts {
    pub entry_template: String,
    pub flavors: BTreeMap<String, u8>,
}
