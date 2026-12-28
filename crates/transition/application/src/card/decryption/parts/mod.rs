use super::decryption_reach::DecryptionReach;
use crate::composition::Composition;

pub struct CardDecryptionParts<C: Composition> {
    pub reach: DecryptionReach,
    pub secret_decryption: C::SecretDecryption,
    pub passphrase_source: C::PassphraseSource,
    pub card_notice: C::CardNotice,
    pub clock: C::Clock,
    pub activity_log: C::ActivityLog,
}
