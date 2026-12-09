pub trait SecretEncryption {
    type Error: core::error::Error;

    fn try_encrypt_secret(
        &self,
        secret: &str,
        recipients: &[String],
        encrypted_file: &str,
    ) -> Result<(), Self::Error>;
}
