use core::cell::RefCell;

use crate::fixture::error::FixtureError;
use crate::port::secret::decryption::SecretDecryption;
use crate::port::secret::decryption::card_recipient::CardRecipient;
use crate::port::secret::decryption::decryption_request::DecryptionRequest;
use crate::port::secret::decryption::recipient_need::RecipientNeed;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct SecretDecryptionFixture {
    secret: String,
    refusal: bool,
    files: RefCell<Vec<String>>,
    purposes: RefCell<Vec<Option<String>>>,
    card_recipients: Vec<CardRecipient>,
    delivered_recipients: RefCell<Vec<CardRecipient>>,
}

impl SecretDecryptionFixture {
    pub fn with_secret(secret: &str) -> Self {
        Self {
            secret: secret.to_owned(),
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

    fn try_decrypt_secrets(
        &self,
        request: &DecryptionRequest,
    ) -> Result<Vec<Vec<u8>>, Self::Error> {
        self.purposes.borrow_mut().push(request.purpose.clone());
        let mut secrets = Vec::new();
        for encrypted_file in &request.encrypted_files {
            self.files.borrow_mut().push(encrypted_file.clone());
            if self.refusal {
                let description = format!("no card opens {encrypted_file}");
                return Err(FixtureError::from(description));
            }
            secrets.push(self.secret.clone().into_bytes());
        }
        Ok(secrets)
    }

    fn try_read_card_recipients(
        &self,
        need: &dyn Fn(&[CardRecipient]) -> RecipientNeed,
    ) -> Result<Vec<CardRecipient>, Self::Error> {
        if self.refusal {
            return Err(FixtureError::from("no card answers".to_owned()));
        }
        let mut gathered = Vec::new();
        if need(&gathered) == RecipientNeed::Satisfied {
            return Ok(gathered);
        }
        for card_recipient in &self.card_recipients {
            gathered.push(card_recipient.clone());
            if need(&gathered) == RecipientNeed::Satisfied {
                break;
            }
        }
        self.delivered_recipients.replace(gathered.clone());
        Ok(gathered)
    }
}
