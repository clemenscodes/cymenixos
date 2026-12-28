use crate::composition::Composition;

pub struct SecretSealingParts<C: Composition> {
    pub passphrase_source: C::PassphraseSource,
    pub secret_encryption: C::SecretEncryption,
    pub activity_log: C::ActivityLog,
}
