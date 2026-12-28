use crate::card::decryption::CardDecryption;
use crate::composition::Composition;

pub struct SecretDivisionParts<C: Composition> {
    pub card_decryption: CardDecryption<C>,
    pub secret_encryption: C::SecretEncryption,
    pub file_system: C::FileSystem,
}
