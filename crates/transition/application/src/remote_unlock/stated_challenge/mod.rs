use crate::port::card_reader::CardChallenge;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct StatedChallenge {
    pub challenge: CardChallenge,
    pub maybe_sealing_salt: Option<String>,
}

impl StatedChallenge {
    #[must_use]
    pub fn maybe_from_line(line: &str) -> Option<Self> {
        let mut words = line.split_whitespace();
        let relying_party = words.next()?;
        let salt = words.next()?;
        let maybe_sealing_salt = words.next().map(str::to_owned);
        Some(Self {
            challenge: CardChallenge {
                relying_party: relying_party.to_owned(),
                salt: salt.to_owned(),
            },
            maybe_sealing_salt,
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_line_of_the_challenge_names_the_relying_party_the_salt_and_the_salt_of_the_sealing() {
        let line = "oro c2FsdA== c2VhbGluZw==";

        let stated = StatedChallenge::maybe_from_line(line);

        assert_eq!(
            stated,
            Some(StatedChallenge {
                challenge: CardChallenge {
                    relying_party: "oro".to_owned(),
                    salt: "c2FsdA==".to_owned(),
                },
                maybe_sealing_salt: Some("c2VhbGluZw==".to_owned()),
            })
        );
    }

    #[test]
    fn a_line_of_the_challenge_without_a_sealing_seals_nothing() {
        let line = "oro c2FsdA==";

        let stated = StatedChallenge::maybe_from_line(line);

        let sealing = stated.and_then(|stated| stated.maybe_sealing_salt);
        assert_eq!(sealing, None);
    }

    #[test]
    fn a_line_without_a_salt_states_no_challenge() {
        let line = "oro";

        let stated = StatedChallenge::maybe_from_line(line);

        assert_eq!(stated, None);
    }
}
