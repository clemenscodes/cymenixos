use serde::Deserialize;
use transition_application::storage::declaration::enrollment::passphrase_secret::PassphraseSecret;
use transition_application::storage::declaration::enrollment::passphrase_secret::parts::PassphraseSecretParts;
use transition_application::storage::declaration::tool::Tool;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct PassphraseDocument {
    source: String,
    name: String,
    decryption: String,
}

impl From<PassphraseDocument> for PassphraseSecret {
    fn from(document: PassphraseDocument) -> Self {
        let PassphraseDocument {
            source,
            name,
            decryption,
        } = document;
        Self::from(PassphraseSecretParts {
            source,
            name,
            decryption: Tool::from(decryption),
        })
    }
}
