use serde::Deserialize;
use transition_application::storage::declaration::enrollment::card::sealing::Sealing;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct SealingDocument {
    salt: String,
}

impl From<SealingDocument> for Sealing {
    fn from(document: SealingDocument) -> Self {
        Self::from(document.salt)
    }
}
