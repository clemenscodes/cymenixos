use crate::decryption_reach::DecryptionReach;

pub struct SecretDecryptionParts<P> {
    pub reach: DecryptionReach,
    pub passphrase_source: P,
}
