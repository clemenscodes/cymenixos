use std::collections::BTreeMap;

use crate::storage::declaration::enrollment::card::sealing::Sealing;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct CardParts {
    pub relying_party: String,
    pub salt: String,
    pub fingerprints: BTreeMap<String, String>,
    pub sealing: Option<Sealing>,
}
