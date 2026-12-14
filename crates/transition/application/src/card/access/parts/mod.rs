use crate::composition::Composition;

pub struct CardAccessParts<C: Composition> {
    pub card_reader: C::CardReader,
    pub secret_decryption: C::SecretDecryption,
}
