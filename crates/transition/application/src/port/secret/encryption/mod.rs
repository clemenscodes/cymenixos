pub mod recipient_coverage;

use recipient_coverage::RecipientCoverage;

pub trait SecretEncryption {
    type Error: core::error::Error;

    fn encrypted_file(&self, path: &str) -> String;

    fn try_encrypt_secret(
        &self,
        secret: &[u8],
        recipients: &[String],
        encrypted_file: &str,
    ) -> Result<(), Self::Error>;

    fn try_derive_recipient(&self, sealing_key: &str) -> Result<String, Self::Error>;

    fn try_derive_identity(&self, sealing_key: &str) -> Result<String, Self::Error>;

    fn try_read_recipient_coverage(
        &self,
        encrypted_file: &str,
        recipients: &[String],
    ) -> Result<RecipientCoverage, Self::Error>;
}
