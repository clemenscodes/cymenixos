#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct CardChallenge {
    pub relying_party: String,
    pub salt: String,
}

pub trait CardReader {
    type Error: core::error::Error;

    fn try_make_credential(&self, relying_party: &str) -> Result<(), Self::Error>;

    fn try_read_secrets(&self, challenge: &CardChallenge) -> Result<Vec<String>, Self::Error>;
}
