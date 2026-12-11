use std::collections::BTreeMap;

use serde::Deserialize;
use transition_core_storage_declaration::enrollment::card::Card;
use transition_core_storage_declaration::enrollment::card::parts::CardParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct CardDocument {
    relying_party: String,
    salt: String,
    #[serde(default)]
    card_fingerprints: BTreeMap<String, String>,
}

impl From<CardDocument> for Card {
    fn from(document: CardDocument) -> Self {
        let CardDocument {
            relying_party,
            salt,
            card_fingerprints,
        } = document;
        Self::from(CardParts {
            relying_party,
            salt,
            fingerprints: card_fingerprints,
        })
    }
}
