use std::collections::BTreeMap;

use crate::storage::layer::consent::Consent;
use crate::storage::layer::finding::Finding;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct StorageWorld {
    pub signatures: BTreeMap<String, String>,
    pub findings: BTreeMap<String, Finding>,
    pub mounts: Vec<String>,
    pub consent: Consent,
}

impl Default for StorageWorld {
    fn default() -> Self {
        Self {
            signatures: BTreeMap::new(),
            findings: BTreeMap::new(),
            mounts: Vec::new(),
            consent: Consent::Refusal,
        }
    }
}
