use crate::composition::Composition;

pub struct SecretDivisionParts<C: Composition> {
    pub secret_decryption: C::SecretDecryption,
    pub secret_encryption: C::SecretEncryption,
    pub file_system: C::FileSystem,
}
