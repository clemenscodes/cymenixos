pub mod card_recipient;

use card_recipient::CardRecipient;

pub trait SecretDecryption {
    type Error: core::error::Error;

    fn try_decrypt_secret(&self, encrypted_file: &str) -> Result<Vec<u8>, Self::Error>;

    fn try_decrypt_secrets(&self, encrypted_files: &[String]) -> Result<Vec<Vec<u8>>, Self::Error>;

    fn try_read_card_recipients(&self) -> Result<Vec<CardRecipient>, Self::Error>;
}
