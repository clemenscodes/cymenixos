pub mod parts;
pub mod sealing;

use std::collections::BTreeMap;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use parts::CardParts;
use sealing::Sealing;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Card {
    relying_party: String,
    salt: String,
    fingerprints: BTreeMap<String, String>,
    sealing: Option<Sealing>,
}

impl Layer for Card {
    type Layer = DomainLayer;
}

impl ValueObject for Card {}

impl From<CardParts> for Card {
    fn from(parts: CardParts) -> Self {
        let CardParts {
            relying_party,
            salt,
            fingerprints,
            sealing,
        } = parts;
        Self {
            relying_party,
            salt,
            fingerprints,
            sealing,
        }
    }
}

impl Card {
    #[must_use]
    pub fn relying_party(&self) -> &str {
        &self.relying_party
    }

    #[must_use]
    pub fn salt(&self) -> &str {
        &self.salt
    }

    #[must_use]
    pub const fn fingerprints(&self) -> &BTreeMap<String, String> {
        &self.fingerprints
    }

    #[must_use]
    pub const fn maybe_sealing(&self) -> Option<&Sealing> {
        self.sealing.as_ref()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_card_names_its_relying_party_and_its_salt() {
        let fingerprints = BTreeMap::from([("matcha".to_owned(), "3f8e1c2a5b7d4e9f".to_owned())]);
        let parts = CardParts {
            relying_party: "oro".to_owned(),
            salt: "c2FsdA==".to_owned(),
            fingerprints: fingerprints.clone(),
            sealing: None,
        };

        let card = Card::from(parts);

        assert_eq!(card.relying_party(), "oro");
        assert_eq!(card.salt(), "c2FsdA==");
        assert_eq!(card.fingerprints(), &fingerprints);
        assert_eq!(card.maybe_sealing(), None);
    }

    #[test]
    fn a_card_that_seals_the_secrets_names_the_salt_of_its_sealing() {
        let parts = CardParts {
            relying_party: "oro".to_owned(),
            salt: "c2FsdA==".to_owned(),
            fingerprints: BTreeMap::new(),
            sealing: Some(Sealing::from("c2VhbGluZw==".to_owned())),
        };

        let card = Card::from(parts);

        let salt = card.maybe_sealing().map(Sealing::salt);
        assert_eq!(salt, Some("c2VhbGluZw=="));
    }
}
