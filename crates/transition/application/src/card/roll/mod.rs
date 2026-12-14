use std::collections::BTreeMap;

use crate::Error;
use crate::remote_unlock::digest::digest_text;

const FINGERPRINT_LENGTH: usize = 16;
const COVERAGE_FLAG: &str = "--partial-cards";

#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum CardCoverage {
    #[default]
    Every,
    Partial,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct NamedCard {
    pub name: String,
    pub fingerprint: String,
}

impl core::str::FromStr for NamedCard {
    type Err = String;

    fn from_str(text: &str) -> Result<Self, Self::Err> {
        let Some((name, fingerprint)) = text.split_once('=') else {
            return Err(format!(
                "{text} names no fingerprint, use <name>=<fingerprint>"
            ));
        };
        Ok(Self {
            name: name.to_owned(),
            fingerprint: fingerprint.to_owned(),
        })
    }
}

#[must_use]
pub fn card_fingerprint(secret: &str) -> String {
    digest_text(secret.as_bytes())
        .chars()
        .take(FINGERPRINT_LENGTH)
        .collect()
}

fn answer_note(card_fingerprints: &BTreeMap<String, String>, fingerprint: &str) -> String {
    card_fingerprints
        .iter()
        .find(|(_, named)| named.as_str() == fingerprint)
        .map_or_else(
            || {
                format!(
                    "a card without a name answered with the fingerprint {fingerprint}; \
                     name it as cards.<name>.fingerprint = \"{fingerprint}\""
                )
            },
            |(name, _)| format!("the card {name} answered"),
        )
}

pub fn try_call_roll(
    card_fingerprints: &BTreeMap<String, String>,
    secrets: &[String],
    coverage: CardCoverage,
) -> Result<Vec<String>, Error> {
    let fingerprints: Vec<String> = secrets
        .iter()
        .map(|secret| card_fingerprint(secret))
        .collect();
    let mut notes: Vec<String> = fingerprints
        .iter()
        .map(|fingerprint| answer_note(card_fingerprints, fingerprint))
        .collect();
    let absent_names: Vec<&str> = card_fingerprints
        .iter()
        .filter(|(_, fingerprint)| !fingerprints.contains(fingerprint))
        .map(|(name, _)| name.as_str())
        .collect();
    if absent_names.is_empty() {
        return Ok(notes);
    }
    let names = absent_names.join(", ");
    match coverage {
        CardCoverage::Every => Err(Error::Card {
            description: format!(
                "the named cards {names} did not answer; plug them in, \
                 or admit their absence with {COVERAGE_FLAG}"
            ),
        }),
        CardCoverage::Partial => {
            notes.push(format!(
                "the named cards {names} did not answer and stay without a key"
            ));
            Ok(notes)
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const MATCHA_SECRET: &str = "bWF0Y2hhIHNlY3JldA==";
    const SEQUWITIE_SECRET: &str = "c2VxdXdpdGllIHNlY3JldA==";
    const STRANGER_SECRET: &str = "c3RyYW5nZXIgc2VjcmV0";

    fn named_cards() -> BTreeMap<String, String> {
        BTreeMap::from([
            ("matcha".to_owned(), card_fingerprint(MATCHA_SECRET)),
            ("sequwitie".to_owned(), card_fingerprint(SEQUWITIE_SECRET)),
        ])
    }

    #[test]
    fn a_named_card_of_the_command_line_names_its_fingerprint_after_its_name() {
        let text = "matcha=3f8e1c2a5b7d4e9f";

        let card = text.parse::<NamedCard>();

        let expectation = NamedCard {
            name: "matcha".to_owned(),
            fingerprint: "3f8e1c2a5b7d4e9f".to_owned(),
        };
        assert_eq!(card, Ok(expectation));
    }

    #[test]
    fn a_fingerprint_is_the_start_of_the_digest_of_the_secret() {
        let secret = "abc";

        let fingerprint = card_fingerprint(secret);

        assert_eq!(fingerprint, "ba7816bf8f01cfea");
    }

    #[test]
    fn every_named_card_that_answers_is_named() {
        let secrets = vec![MATCHA_SECRET.to_owned(), SEQUWITIE_SECRET.to_owned()];

        let outcome = try_call_roll(&named_cards(), &secrets, CardCoverage::Every);

        let notes = vec![
            "the card matcha answered".to_owned(),
            "the card sequwitie answered".to_owned(),
        ];
        assert_eq!(outcome, Ok(notes));
    }

    #[test]
    fn a_named_card_that_does_not_answer_fails_the_roll_by_its_name() {
        let secrets = vec![MATCHA_SECRET.to_owned()];

        let outcome = try_call_roll(&named_cards(), &secrets, CardCoverage::Every);

        let description = "the named cards sequwitie did not answer; plug them in, \
                           or admit their absence with --partial-cards"
            .to_owned();
        assert_eq!(outcome, Err(Error::Card { description }));
    }

    #[test]
    fn a_partial_roll_names_the_absent_card_and_goes_on() {
        let secrets = vec![MATCHA_SECRET.to_owned()];

        let outcome = try_call_roll(&named_cards(), &secrets, CardCoverage::Partial);

        let notes = vec![
            "the card matcha answered".to_owned(),
            "the named cards sequwitie did not answer and stay without a key".to_owned(),
        ];
        assert_eq!(outcome, Ok(notes));
    }

    #[test]
    fn a_card_without_a_name_is_printed_with_its_fingerprint() {
        let secrets = vec![STRANGER_SECRET.to_owned()];
        let fingerprint = card_fingerprint(STRANGER_SECRET);

        let outcome = try_call_roll(&BTreeMap::new(), &secrets, CardCoverage::Every);

        let note = format!(
            "a card without a name answered with the fingerprint {fingerprint}; \
             name it as cards.<name>.fingerprint = \"{fingerprint}\""
        );
        assert_eq!(outcome, Ok(vec![note]));
    }
}
