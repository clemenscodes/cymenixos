use crate::firmware_image::FirmwareImage;
use crate::storage::declaration::enrollment::card::Card;
use crate::storage::declaration::enrollment::passphrase_secret::PassphraseSecret;
use crate::storage::declaration::tool::Tool;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct EnrollmentParts {
    pub cards: Vec<Card>,
    pub passphrase: Option<PassphraseSecret>,
    pub firmware: Option<FirmwareImage>,
    pub addition: Tool,
    pub removal: Tool,
}
