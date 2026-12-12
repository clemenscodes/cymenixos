mod card;

use serde::Deserialize;
use transition_core_storage_declaration::enrollment::Enrollment;
use transition_core_storage_declaration::enrollment::card::Card;
use transition_core_storage_declaration::enrollment::parts::EnrollmentParts;
use transition_core_storage_declaration::tool::Tool;

use card::CardDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct EnrollmentDocument {
    cards: Vec<CardDocument>,
    passphrase_source: Option<String>,
    firmware_source: Option<String>,
    addition: String,
}

impl From<EnrollmentDocument> for Enrollment {
    fn from(document: EnrollmentDocument) -> Self {
        let EnrollmentDocument {
            cards,
            passphrase_source,
            firmware_source,
            addition,
        } = document;
        let parts = EnrollmentParts {
            cards: cards.into_iter().map(Card::from).collect(),
            passphrase_source,
            firmware_source,
            addition: Tool::from(addition),
        };
        Self::from(parts)
    }
}
