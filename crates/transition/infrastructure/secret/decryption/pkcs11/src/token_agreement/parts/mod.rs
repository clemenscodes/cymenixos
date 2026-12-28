use cryptoki::context::Pkcs11;
use cryptoki::slot::Slot;
use transition_application::port::secret::decryption::token_location::TokenLocation;

pub struct TokenAgreementParts {
    pub context: Pkcs11,
    pub slot: Slot,
    pub token: usize,
    pub location: TokenLocation,
    pub subject: String,
    pub touch_retries: u32,
}
