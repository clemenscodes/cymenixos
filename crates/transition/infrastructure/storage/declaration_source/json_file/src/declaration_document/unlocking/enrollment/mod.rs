mod card;
mod firmware;
mod passphrase;

use serde::Deserialize;
use transition_application::firmware_image::FirmwareImage;
use transition_application::storage::declaration::enrollment::Enrollment;
use transition_application::storage::declaration::enrollment::card::Card;
use transition_application::storage::declaration::enrollment::parts::EnrollmentParts;
use transition_application::storage::declaration::enrollment::passphrase_secret::PassphraseSecret;
use transition_application::storage::declaration::tool::Tool;

use card::CardDocument;
use firmware::FirmwareDocument;
use passphrase::PassphraseDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct EnrollmentDocument {
    cards: Vec<CardDocument>,
    passphrase: Option<PassphraseDocument>,
    firmware: Option<FirmwareDocument>,
    addition: String,
    removal: String,
}

impl From<EnrollmentDocument> for Enrollment {
    fn from(document: EnrollmentDocument) -> Self {
        let EnrollmentDocument {
            cards,
            passphrase,
            firmware,
            addition,
            removal,
        } = document;
        let parts = EnrollmentParts {
            cards: cards.into_iter().map(Card::from).collect(),
            passphrase: passphrase.map(PassphraseSecret::from),
            firmware: firmware.map(FirmwareImage::from),
            addition: Tool::from(addition),
            removal: Tool::from(removal),
        };
        Self::from(parts)
    }
}
