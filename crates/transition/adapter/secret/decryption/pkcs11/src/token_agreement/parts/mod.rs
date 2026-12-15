use cryptoki::context::Pkcs11;
use cryptoki::slot::Slot;

use crate::token_place::TokenPlace;

pub struct TokenAgreementParts {
    pub context: Pkcs11,
    pub slot: Slot,
    pub token: usize,
    pub place: TokenPlace,
    pub subject: String,
}
