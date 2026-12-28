use crate::storage::declaration::enrollment::card::Card;
use crate::storage::declaration::enrollment::passphrase_secret::PassphraseSecret;
use crate::storage::declaration::tool::Tool;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct EnrollmentParts {
    pub cards: Vec<Card>,
    pub passphrase: Option<PassphraseSecret>,
    pub firmware_source: Option<String>,
    pub addition: Tool,
}
