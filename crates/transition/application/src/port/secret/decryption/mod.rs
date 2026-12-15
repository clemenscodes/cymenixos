pub mod card_recipient;
pub mod decryption_request;
pub mod recipient_need;

use card_recipient::CardRecipient;
use decryption_request::DecryptionRequest;
use recipient_need::RecipientNeed;

pub trait SecretDecryption {
    type Error: core::error::Error;

    fn try_decrypt_secrets(&self, request: &DecryptionRequest)
    -> Result<Vec<Vec<u8>>, Self::Error>;

    fn try_read_card_recipients(
        &self,
        need: &dyn Fn(&[CardRecipient]) -> RecipientNeed,
    ) -> Result<Vec<CardRecipient>, Self::Error>;
}
