use crate::firmware_image::FirmwareImage;
use crate::storage::declaration::enrollment::passphrase_secret::PassphraseSecret;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SealingChallenge {
    pub relying_party: String,
    pub passphrase: PassphraseSecret,
    pub maybe_salt: Option<String>,
    pub maybe_firmware: Option<FirmwareImage>,
}
