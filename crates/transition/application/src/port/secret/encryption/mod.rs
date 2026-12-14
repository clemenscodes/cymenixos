pub trait SecretEncryption {
    type Error: core::error::Error;

    fn encrypted_file(&self, path: &str) -> String;

    fn try_encrypt_secret(
        &self,
        secret: &str,
        recipients: &[String],
        encrypted_file: &str,
    ) -> Result<(), Self::Error>;
}
