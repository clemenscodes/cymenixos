use crate::decryption_reach::DecryptionReach;

pub struct SecretDecryptionParts<P, N> {
    pub reach: DecryptionReach,
    pub passphrase_source: P,
    pub card_notice: N,
}
