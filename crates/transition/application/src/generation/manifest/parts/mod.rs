use crate::generation::home::Home;
use crate::generation::manifest_entry::ManifestEntry;
use crate::permission::grant::Grant;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ManifestParts {
    pub entries: Vec<ManifestEntry>,
    pub grants: Vec<Grant>,
    pub homes: Vec<Home>,
}
