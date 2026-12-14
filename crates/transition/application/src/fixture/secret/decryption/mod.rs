use core::cell::RefCell;

use crate::fixture::error::FixtureError;
use crate::port::secret::decryption::SecretDecryption;
use crate::port::secret::decryption::card_recipient::CardRecipient;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct SecretDecryptionFixture {
    secret: String,
    refusal: bool,
    files: RefCell<Vec<String>>,
    card_recipients: Vec<CardRecipient>,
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

    pub fn files(&self) -> Vec<String> {
        self.files.borrow().clone()
    }
}

impl SecretDecryption for SecretDecryptionFixture {
    type Error = FixtureError;

    fn try_decrypt_secret(&self, encrypted_file: &str) -> Result<Vec<u8>, Self::Error> {
        self.files.borrow_mut().push(encrypted_file.to_owned());
        if self.refusal {
            let description = format!("no card opens {encrypted_file}");
            return Err(FixtureError::from(description));
        }
        Ok(self.secret.clone().into_bytes())
    }

    fn try_decrypt_secrets(&self, encrypted_files: &[String]) -> Result<Vec<Vec<u8>>, Self::Error> {
        encrypted_files
            .iter()
            .map(|encrypted_file| self.try_decrypt_secret(encrypted_file))
            .collect()
    }

    fn try_read_card_recipients(&self) -> Result<Vec<CardRecipient>, Self::Error> {
        if self.refusal {
            return Err(FixtureError::from("no card answers".to_owned()));
        }
        Ok(self.card_recipients.clone())
    }
}
