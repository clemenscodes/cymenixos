use transition_core_permission::grant::Grant;

use crate::home::Home;
use crate::manifest_entry::ManifestEntry;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ManifestParts {
    pub entries: Vec<ManifestEntry>,
    pub grants: Vec<Grant>,
    pub homes: Vec<Home>,
}
