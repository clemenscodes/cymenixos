pub mod secret_pair;

use secret_pair::SecretPair;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct CardChallenge {
    pub relying_party: String,
    pub salt: String,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum CredentialAbsence {
    Omission,
    Creation,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum CardGathering {
    Race,
    Collection { card_count: usize },
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct CardRoute {
    pub name: String,
    pub program: String,
    pub arguments: Vec<String>,
}

pub trait CardReader {
    type Error: core::error::Error;

    fn try_make_credential(&self, relying_party: &str) -> Result<(), Self::Error>;

    fn try_read_secrets(
        &self,
        challenge: &CardChallenge,
        absence: CredentialAbsence,
        gathering: CardGathering,
        routes: &[CardRoute],
    ) -> Result<Vec<String>, Self::Error>;

    fn try_read_secret_pairs(
        &self,
        challenge: &CardChallenge,
        sealing_salt: &str,
        absence: CredentialAbsence,
        gathering: CardGathering,
        routes: &[CardRoute],
    ) -> Result<Vec<SecretPair>, Self::Error>;
}
