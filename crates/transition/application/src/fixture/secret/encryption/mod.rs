use core::cell::RefCell;

use crate::fixture::error::FixtureError;
use crate::port::secret::encryption::SecretEncryption;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct SecretEncryptionFixture {
    records: RefCell<Vec<String>>,
}

impl SecretEncryptionFixture {
    pub fn records(&self) -> Vec<String> {
        self.records.borrow().clone()
    }
}

impl SecretEncryption for SecretEncryptionFixture {
    type Error = FixtureError;

    fn encrypted_file(&self, path: &str) -> String {
        format!("{path}.encrypted")
    }

    fn try_encrypt_secret(
        &self,
        secret: &str,
        recipients: &[String],
        encrypted_file: &str,
    ) -> Result<(), Self::Error> {
        let record = format!(
            "{secret} for {} into {encrypted_file}",
            recipients.join(" ")
        );
        self.records.borrow_mut().push(record);
        Ok(())
    }
}
