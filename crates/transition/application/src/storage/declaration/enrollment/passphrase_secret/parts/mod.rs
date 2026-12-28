use crate::storage::declaration::tool::Tool;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PassphraseSecretParts {
    pub source: String,
    pub name: String,
    pub decryption: Tool,
}
