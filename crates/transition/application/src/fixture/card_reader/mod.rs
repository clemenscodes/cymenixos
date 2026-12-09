use core::cell::RefCell;

use crate::fixture::error::FixtureError;
use crate::port::card_reader::CardChallenge;
use crate::port::card_reader::CardReader;
use crate::port::card_reader::CredentialAbsence;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct CardReaderFixture {
    secrets: Vec<String>,
    credentials: RefCell<Vec<String>>,
    challenges: RefCell<Vec<CardChallenge>>,
}

impl CardReaderFixture {
    pub fn with_secrets(secrets: &[&str]) -> Self {
        Self {
            secrets: secrets.iter().copied().map(str::to_owned).collect(),
            ..Self::default()
        }
    }

    pub fn credentials(&self) -> Vec<String> {
        self.credentials.borrow().clone()
    }

    pub fn challenges(&self) -> Vec<CardChallenge> {
        self.challenges.borrow().clone()
    }
}

impl CardReader for CardReaderFixture {
    type Error = FixtureError;

    fn try_make_credential(&self, relying_party: &str) -> Result<(), Self::Error> {
        self.credentials.borrow_mut().push(relying_party.to_owned());
        Ok(())
    }

    fn try_read_secrets(
        &self,
        challenge: &CardChallenge,
        absence: CredentialAbsence,
    ) -> Result<Vec<String>, Self::Error> {
        self.challenges.borrow_mut().push(challenge.clone());
        match absence {
            CredentialAbsence::Omission => {}
            CredentialAbsence::Creation => {
                let record = format!("{} where absent", challenge.relying_party);
                self.credentials.borrow_mut().push(record);
            }
        }
        Ok(self.secrets.clone())
    }
}
