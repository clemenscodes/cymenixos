pub mod card;
pub mod parts;
pub mod passphrase_secret;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::tool::Tool;
use card::Card;
use parts::EnrollmentParts;
use passphrase_secret::PassphraseSecret;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Enrollment {
    cards: Vec<Card>,
    passphrase: Option<PassphraseSecret>,
    firmware_source: Option<String>,
    addition: Tool,
}

impl Layer for Enrollment {
    type Layer = DomainLayer;
}

impl ValueObject for Enrollment {}

impl From<EnrollmentParts> for Enrollment {
    fn from(parts: EnrollmentParts) -> Self {
        let EnrollmentParts {
            cards,
            passphrase,
            firmware_source,
            addition,
        } = parts;
        Self {
            cards,
            passphrase,
            firmware_source,
            addition,
        }
    }
}

impl Enrollment {
    #[must_use]
    pub fn cards(&self) -> &[Card] {
        &self.cards
    }

    #[must_use]
    pub const fn maybe_passphrase(&self) -> Option<&PassphraseSecret> {
        self.passphrase.as_ref()
    }

    #[must_use]
    pub fn maybe_firmware_source(&self) -> Option<&str> {
        self.firmware_source.as_deref()
    }

    #[must_use]
    pub fn addition(&self) -> &Tool {
        &self.addition
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use card::parts::CardParts;
    use passphrase_secret::parts::PassphraseSecretParts;

    #[test]
    fn an_enrollment_names_its_cards_and_the_secret_of_its_passphrase() {
        let card = Card::from(CardParts {
            relying_party: "oro".to_owned(),
            salt: "c2FsdA==".to_owned(),
            fingerprints: std::collections::BTreeMap::new(),
            sealing: None,
        });
        let passphrase = PassphraseSecret::from(PassphraseSecretParts {
            source: "/nix/store/a-passphrase.age".to_owned(),
            name: "unlocking/passphrase".to_owned(),
            decryption: Tool::from("/nix/store/a-decryption/bin/card_decryption"),
        });
        let parts = EnrollmentParts {
            cards: vec![card.clone()],
            passphrase: Some(passphrase.clone()),
            firmware_source: Some("/dev/mtd0".to_owned()),
            addition: Tool::from("/nix/store/a-luks-addition/bin/luks-addition"),
        };

        let enrollment = Enrollment::from(parts);

        assert_eq!(enrollment.cards(), &[card]);
        assert_eq!(enrollment.maybe_passphrase(), Some(&passphrase));
        assert_eq!(
            enrollment.addition().text(),
            "/nix/store/a-luks-addition/bin/luks-addition"
        );
    }
}
