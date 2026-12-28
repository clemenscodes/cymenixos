use alloc::collections::BTreeMap;
use alloc::string::String;
use alloc::vec::Vec;

use crate::entry::Entry;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ExpansionParts {
    pub entries: Vec<Entry>,
    pub entry_names: BTreeMap<String, Vec<String>>,
}
