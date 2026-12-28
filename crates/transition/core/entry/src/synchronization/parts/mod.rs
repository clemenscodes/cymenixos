use alloc::collections::BTreeMap;
use alloc::string::String;
use alloc::vec::Vec;

use crate::entry::Entry;
use crate::presence::Presence;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SynchronizationParts {
    pub desired_entries: Vec<Entry>,
    pub previous_entries: Vec<Entry>,
    pub presences: BTreeMap<String, Presence>,
}
