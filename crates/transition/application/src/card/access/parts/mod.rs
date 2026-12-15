use crate::composition::Composition;

pub struct CardAccessParts<C: Composition> {
    pub card_reader: C::CardReader,
    pub program_runner: C::ProgramRunner,
    pub secret_decryption: C::SecretDecryption,
    pub secret_encryption: C::SecretEncryption,
}
