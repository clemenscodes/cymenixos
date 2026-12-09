use core::cell::RefCell;

use crate::fixture::error::FixtureError;
use crate::port::secret_decryption::SecretDecryption;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct SecretDecryptionFixture {
    secret: String,
    files: RefCell<Vec<String>>,
}

impl SecretDecryptionFixture {
    pub fn with_secret(secret: &str) -> Self {
        Self {
            secret: secret.to_owned(),
            ..Self::default()
        }
    }

    pub fn files(&self) -> Vec<String> {
        self.files.borrow().clone()
    }
}

impl SecretDecryption for SecretDecryptionFixture {
    type Error = FixtureError;

    fn try_decrypt_secret(&self, encrypted_file: &str) -> Result<String, Self::Error> {
        self.files.borrow_mut().push(encrypted_file.to_owned());
        Ok(self.secret.clone())
    }
}
