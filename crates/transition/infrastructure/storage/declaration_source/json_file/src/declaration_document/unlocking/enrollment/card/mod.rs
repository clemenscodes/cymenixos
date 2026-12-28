pub mod sealing;

use std::collections::BTreeMap;

use serde::Deserialize;
use transition_application::storage::declaration::enrollment::card::Card;
use transition_application::storage::declaration::enrollment::card::parts::CardParts;
use transition_application::storage::declaration::enrollment::card::sealing::Sealing;

use sealing::SealingDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct CardDocument {
    relying_party: String,
    salt: String,
    #[serde(default)]
    card_fingerprints: BTreeMap<String, String>,
    #[serde(default)]
    sealing: Option<SealingDocument>,
}

impl From<CardDocument> for Card {
    fn from(document: CardDocument) -> Self {
        let CardDocument {
            relying_party,
            salt,
            card_fingerprints,
            sealing,
        } = document;
        Self::from(CardParts {
            relying_party,
            salt,
            fingerprints: card_fingerprints,
            sealing: sealing.map(Sealing::from),
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_card_of_the_declaration_reads_the_salt_of_its_sealing() -> Result<(), serde_json::Error> {
        let text = r#"{"relying_party": "oro", "salt": "c2FsdA==", "card_fingerprints": {},
            "sealing": {"salt": "KG6BYUy8TcrtQz5WM4l670zvx/poQWDnemOEJ5JmgZ8="}}"#;
        let document: CardDocument = serde_json::from_str(text)?;

        let card = Card::from(document);

        let salt = card.maybe_sealing().map(Sealing::salt);
        assert_eq!(salt, Some("KG6BYUy8TcrtQz5WM4l670zvx/poQWDnemOEJ5JmgZ8="));
        Ok(())
    }

    #[test]
    fn a_card_of_the_declaration_without_a_sealing_seals_nothing() -> Result<(), serde_json::Error>
    {
        let text = r#"{"relying_party": "oro", "salt": "c2FsdA==", "sealing": null}"#;
        let document: CardDocument = serde_json::from_str(text)?;

        let card = Card::from(document);

        assert_eq!(card.maybe_sealing(), None);
        Ok(())
    }
}
