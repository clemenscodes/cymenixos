pub trait SecretDecryption {
    type Error: core::error::Error;

    fn try_decrypt_secret(&self, encrypted_file: &str) -> Result<String, Self::Error>;
}
