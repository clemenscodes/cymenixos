use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct CardSeal {
    pub maybe_fingerprint: Option<String>,
    pub recipient: String,
}

impl fmt::Display for CardSeal {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match &self.maybe_fingerprint {
            Some(fingerprint) => {
                write!(formatter, "card {fingerprint} seals for {}", self.recipient)
            }
            None => write!(formatter, "a card seals for {}", self.recipient),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_seal_names_the_fingerprint_of_its_card_and_its_recipient() {
        let seal = CardSeal {
            maybe_fingerprint: Some("3f8e1c2a5b7d4e9f".to_owned()),
            recipient: "age1first".to_owned(),
        };

        let line = seal.to_string();

        assert_eq!(line, "card 3f8e1c2a5b7d4e9f seals for age1first");
    }

    #[test]
    fn a_seal_without_the_salt_of_its_factor_names_no_fingerprint() {
        let seal = CardSeal {
            maybe_fingerprint: None,
            recipient: "age1first".to_owned(),
        };

        let line = seal.to_string();

        assert_eq!(line, "a card seals for age1first");
    }
}
