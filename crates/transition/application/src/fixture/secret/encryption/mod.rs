use core::cell::RefCell;

use crate::fixture::error::FixtureError;
use crate::port::secret::encryption::SecretEncryption;
use crate::port::secret::encryption::recipient_coverage::RecipientCoverage;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct SecretEncryptionFixture {
    file_recipients: Vec<String>,
    records: RefCell<Vec<String>>,
}

impl SecretEncryptionFixture {
    pub fn with_file_recipients(file_recipients: &[&str]) -> Self {
        Self {
            file_recipients: file_recipients.iter().copied().map(str::to_owned).collect(),
            ..Self::default()
        }
    }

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
        secret: &[u8],
        recipients: &[String],
        encrypted_file: &str,
    ) -> Result<(), Self::Error> {
        let record = format!(
            "{} for {} into {encrypted_file}",
            String::from_utf8_lossy(secret),
            recipients.join(" ")
        );
        self.records.borrow_mut().push(record);
        Ok(())
    }

    fn try_derive_recipient(&self, sealing_key: &str) -> Result<String, Self::Error> {
        Ok(format!("recipient of {sealing_key}"))
    }

    fn try_derive_identity(&self, sealing_key: &str) -> Result<String, Self::Error> {
        Ok(format!("identity of {sealing_key}"))
    }

    fn try_read_recipient_coverage(
        &self,
        encrypted_file: &str,
        recipients: &[String],
    ) -> Result<RecipientCoverage, Self::Error> {
        let named_recipients = recipients
            .iter()
            .filter(|recipient| self.file_recipients.contains(recipient))
            .cloned()
            .collect();
        let losses = self
            .file_recipients
            .iter()
            .filter(|recipient| !recipients.contains(recipient))
            .map(|recipient| format!("{recipient} of {encrypted_file}"))
            .collect();
        Ok(RecipientCoverage {
            recipients: named_recipients,
            losses,
        })
    }
}
