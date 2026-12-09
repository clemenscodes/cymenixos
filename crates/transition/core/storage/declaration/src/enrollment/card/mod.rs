pub mod parts;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use parts::CardParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Card {
    relying_party: String,
    salt: String,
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
        } = parts;
        Self {
            relying_party,
            salt,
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
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_card_names_its_relying_party_and_its_salt() {
        let parts = CardParts {
            relying_party: "oro".to_owned(),
            salt: "c2FsdA==".to_owned(),
        };

        let card = Card::from(parts);

        assert_eq!((card.relying_party(), card.salt()), ("oro", "c2FsdA=="));
    }
}
