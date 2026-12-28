mod card;
mod passphrase;

use serde::Deserialize;
use transition_application::storage::declaration::enrollment::Enrollment;
use transition_application::storage::declaration::enrollment::card::Card;
use transition_application::storage::declaration::enrollment::parts::EnrollmentParts;
use transition_application::storage::declaration::enrollment::passphrase_secret::PassphraseSecret;
use transition_application::storage::declaration::tool::Tool;

use card::CardDocument;
use passphrase::PassphraseDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct EnrollmentDocument {
    cards: Vec<CardDocument>,
    passphrase: Option<PassphraseDocument>,
    firmware_source: Option<String>,
    addition: String,
}

impl From<EnrollmentDocument> for Enrollment {
    fn from(document: EnrollmentDocument) -> Self {
        let EnrollmentDocument {
            cards,
            passphrase,
            firmware_source,
            addition,
        } = document;
        let parts = EnrollmentParts {
            cards: cards.into_iter().map(Card::from).collect(),
            passphrase: passphrase.map(PassphraseSecret::from),
            firmware_source,
            addition: Tool::from(addition),
        };
        Self::from(parts)
    }
}
