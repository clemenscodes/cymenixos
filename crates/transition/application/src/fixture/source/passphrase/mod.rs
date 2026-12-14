use crate::fixture::error::FixtureError;
use crate::port::source::passphrase::PassphraseSource;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct PassphraseSourceFixture {
    pub passphrase: String,
}

impl PassphraseSource for PassphraseSourceFixture {
    type Error = FixtureError;

    fn try_read_passphrase(&self, _: &str) -> Result<String, Self::Error> {
        Ok(self.passphrase.clone())
    }

    fn try_read_new_passphrase(&self, _: &str) -> Result<String, Self::Error> {
        Ok(self.passphrase.clone())
    }

    fn stop_requests(&self) {}
}
