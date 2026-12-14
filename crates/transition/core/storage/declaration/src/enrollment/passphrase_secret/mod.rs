pub mod parts;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::tool::Tool;
use parts::PassphraseSecretParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PassphraseSecret {
    source: String,
    name: String,
    decryption: Tool,
}

impl Layer for PassphraseSecret {
    type Layer = DomainLayer;
}

impl ValueObject for PassphraseSecret {}

impl From<PassphraseSecretParts> for PassphraseSecret {
    fn from(parts: PassphraseSecretParts) -> Self {
        let PassphraseSecretParts {
            source,
            name,
            decryption,
        } = parts;
        Self {
            source,
            name,
            decryption,
        }
    }
}

impl PassphraseSecret {
    #[must_use]
    pub fn source(&self) -> &str {
        &self.source
    }

    #[must_use]
    pub fn name(&self) -> &str {
        &self.name
    }

    #[must_use]
    pub const fn decryption(&self) -> &Tool {
        &self.decryption
    }

    #[must_use]
    pub fn decryption_arguments(&self) -> Vec<String> {
        vec![self.source.clone(), self.name.clone()]
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_passphrase_secret_hands_its_decryption_its_source_and_its_name() {
        let secret = PassphraseSecret::from(PassphraseSecretParts {
            source: "/nix/store/a-passphrase.age".to_owned(),
            name: "unlocking/passphrase".to_owned(),
            decryption: Tool::from("/nix/store/a-decryption/bin/card_decryption"),
        });

        assert_eq!(secret.source(), "/nix/store/a-passphrase.age");
        assert_eq!(secret.name(), "unlocking/passphrase");
        assert_eq!(
            secret.decryption().text(),
            "/nix/store/a-decryption/bin/card_decryption"
        );
        assert_eq!(
            secret.decryption_arguments(),
            vec![
                "/nix/store/a-passphrase.age".to_owned(),
                "unlocking/passphrase".to_owned()
            ]
        );
    }
}
