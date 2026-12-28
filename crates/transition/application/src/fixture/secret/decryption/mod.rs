use core::cell::RefCell;

use crate::card::race_decision::RaceDecision;
use crate::fixture::error::FixtureError;
use crate::fixture::secret::token_session::TokenSessionFixture;
use crate::port::secret::decryption::SecretDecryption;
use crate::port::secret::decryption::card_recipient::CardRecipient;
use crate::port::secret::decryption::decryption_subject::DecryptionSubject;
use crate::port::secret::decryption::location_recipients::LocationRecipients;
use crate::port::secret::decryption::plaintext_answer::PlaintextAnswer;
use crate::port::secret::decryption::plaintext_outcome::PlaintextOutcome;
use crate::port::secret::decryption::session_outcome::SessionOutcome;
use crate::port::secret::decryption::token_location::TokenLocation;

#[derive(Debug, Default)]
pub struct SecretDecryptionFixture {
    secret: String,
    refusal: bool,
    files: RefCell<Vec<String>>,
    purposes: RefCell<Vec<Option<String>>>,
    card_recipients: Vec<CardRecipient>,
    delivered_recipients: RefCell<Vec<CardRecipient>>,
    session: TokenSessionFixture,
}

impl SecretDecryptionFixture {
    pub fn with_secret(secret: &str) -> Self {
        Self {
            secret: secret.to_owned(),
            ..Self::default()
        }
    }

    pub fn with_session(session: TokenSessionFixture) -> Self {
        Self {
            session,
            ..Self::default()
        }
    }

    pub fn with_refusal() -> Self {
        Self {
            refusal: true,
            ..Self::default()
        }
    }

    pub fn with_card_recipients(secret: &str, card_recipients: &[CardRecipient]) -> Self {
        Self {
            secret: secret.to_owned(),
            card_recipients: card_recipients.to_vec(),
            ..Self::default()
        }
    }

    pub fn delivered_recipients(&self) -> Vec<CardRecipient> {
        self.delivered_recipients.borrow().clone()
    }

    pub fn files(&self) -> Vec<String> {
        self.files.borrow().clone()
    }

    pub fn purposes(&self) -> Vec<Option<String>> {
        self.purposes.borrow().clone()
    }
}

impl SecretDecryption for SecretDecryptionFixture {
    type Error = FixtureError;
    type Session = TokenSessionFixture;

    fn try_read_locations(&self) -> Result<Vec<TokenLocation>, Self::Error> {
        let mut locations = vec![TokenLocation::Here];
        for position in 1..self.card_recipients.len() {
            locations.push(TokenLocation::Machine {
                name: format!("machine-{position}"),
            });
        }
        Ok(locations)
    }

    fn try_release_cards(&self, _: &[TokenLocation]) -> Result<(), Self::Error> {
        Ok(())
    }

    fn watch_input(&self) {}

    fn try_ask_locations(
        &self,
        _: &[TokenLocation],
        subject: &DecryptionSubject<'_>,
        decision: &dyn Fn(&[PlaintextOutcome]) -> RaceDecision,
    ) -> Result<Vec<PlaintextOutcome>, Self::Error> {
        self.purposes
            .borrow_mut()
            .push(Some(subject.purpose.to_owned()));
        self.files
            .borrow_mut()
            .extend(subject.encrypted_files.iter().cloned());
        let answer = if self.refusal {
            PlaintextAnswer::Failure {
                description: "no card opens the files".to_owned(),
            }
        } else {
            let plaintexts = subject
                .encrypted_files
                .iter()
                .map(|_| self.secret.clone().into_bytes())
                .collect();
            PlaintextAnswer::Plaintexts { plaintexts }
        };
        let outcomes = vec![PlaintextOutcome {
            position: 0,
            answer,
        }];
        decision(&outcomes);
        Ok(outcomes)
    }

    fn try_ask_recipients(
        &self,
        _: &[TokenLocation],
        decision: &dyn Fn(&[LocationRecipients]) -> RaceDecision,
    ) -> Result<Vec<LocationRecipients>, Self::Error> {
        if self.refusal {
            return Err(FixtureError::from("no card answers".to_owned()));
        }
        let mut answers = Vec::new();
        for (position, card_recipient) in self.card_recipients.iter().enumerate() {
            answers.push(LocationRecipients {
                position,
                recipients: vec![card_recipient.clone()],
            });
            self.delivered_recipients
                .borrow_mut()
                .push(card_recipient.clone());
            if decision(&answers) == RaceDecision::Closed {
                break;
            }
        }
        Ok(answers)
    }

    fn try_open_session(
        &self,
        _: &TokenLocation,
    ) -> Result<SessionOutcome<Self::Session>, Self::Error> {
        if self.session.take_absence() {
            return Ok(SessionOutcome::Absence {
                cause: "no token".to_owned(),
            });
        }
        Ok(SessionOutcome::Session {
            session: self.session.clone(),
        })
    }

    fn try_decrypt_with_identity(
        &self,
        _: &str,
        encrypted_files: &[String],
    ) -> Result<Vec<Vec<u8>>, Self::Error> {
        Ok(encrypted_files
            .iter()
            .map(|_| self.secret.clone().into_bytes())
            .collect())
    }

    fn try_read_identity_recipients(&self, _: &str) -> Result<Vec<CardRecipient>, Self::Error> {
        Ok(self.card_recipients.clone())
    }
}
