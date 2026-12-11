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
    Collection,
}

pub trait CardReader {
    type Error: core::error::Error;

    fn try_make_credential(&self, relying_party: &str) -> Result<(), Self::Error>;

    fn try_read_secrets(
        &self,
        challenge: &CardChallenge,
        absence: CredentialAbsence,
        gathering: CardGathering,
    ) -> Result<Vec<String>, Self::Error>;
}
