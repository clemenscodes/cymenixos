use core::cell::RefCell;

use crate::fixture::error::FixtureError;
use crate::port::card_reader::CardChallenge;
use crate::port::card_reader::CardGathering;
use crate::port::card_reader::CardReader;
use crate::port::card_reader::CardRoute;
use crate::port::card_reader::CredentialAbsence;
use crate::port::card_reader::secret_pair::SecretPair;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct CardReaderFixture {
    secrets: Vec<String>,
    credentials: RefCell<Vec<String>>,
    challenges: RefCell<Vec<CardChallenge>>,
    gatherings: RefCell<Vec<CardGathering>>,
    routes: RefCell<Vec<Vec<CardRoute>>>,
    sealing_salts: RefCell<Vec<String>>,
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

    pub fn gatherings(&self) -> Vec<CardGathering> {
        self.gatherings.borrow().clone()
    }

    pub fn routes(&self) -> Vec<Vec<CardRoute>> {
        self.routes.borrow().clone()
    }

    pub fn sealing_salts(&self) -> Vec<String> {
        self.sealing_salts.borrow().clone()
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
        gathering: CardGathering,
        routes: &[CardRoute],
    ) -> Result<Vec<String>, Self::Error> {
        self.challenges.borrow_mut().push(challenge.clone());
        self.routes.borrow_mut().push(routes.to_vec());
        self.gatherings.borrow_mut().push(gathering);
        match absence {
            CredentialAbsence::Omission => {}
            CredentialAbsence::Creation => {
                let record = format!("{} where absent", challenge.relying_party);
                self.credentials.borrow_mut().push(record);
            }
        }
        Ok(self.secrets.clone())
    }

    fn try_read_secret_pairs(
        &self,
        challenge: &CardChallenge,
        sealing_salt: &str,
        absence: CredentialAbsence,
        gathering: CardGathering,
        routes: &[CardRoute],
    ) -> Result<Vec<SecretPair>, Self::Error> {
        self.challenges.borrow_mut().push(challenge.clone());
        self.sealing_salts
            .borrow_mut()
            .push(sealing_salt.to_owned());
        self.gatherings.borrow_mut().push(gathering);
        self.routes.borrow_mut().push(routes.to_vec());
        match absence {
            CredentialAbsence::Omission => {}
            CredentialAbsence::Creation => {
                let record = format!("{} where absent", challenge.relying_party);
                self.credentials.borrow_mut().push(record);
            }
        }
        let pairs = self
            .secrets
            .iter()
            .map(|secret| SecretPair {
                secret: secret.clone(),
                sealing_secret: format!("{secret} sealing"),
            })
            .collect();
        Ok(pairs)
    }
}
