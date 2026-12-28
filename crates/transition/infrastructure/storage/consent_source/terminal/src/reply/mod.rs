use transition_application::storage::layer::consent::Consent;

const LINE_ENDINGS: [char; 2] = ['\n', '\r'];

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Reply {
    text: String,
}

impl From<String> for Reply {
    fn from(text: String) -> Self {
        Self { text }
    }
}

impl Reply {
    pub fn consent(&self, expectation: &str) -> Consent {
        let line = self.text.trim_end_matches(LINE_ENDINGS);
        if line == expectation {
            Consent::Overwrite
        } else {
            Consent::Refusal
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn exactly_the_expected_line_is_an_overwrite() {
        let reply = Reply::from("cymenixos-target\n".to_owned());

        let consent = reply.consent("cymenixos-target");

        assert_eq!(consent, Consent::Overwrite);
    }

    #[test]
    fn a_line_with_more_than_the_expectation_is_a_refusal() {
        let replies = [
            Reply::from(" cymenixos-target\n".to_owned()),
            Reply::from("cymenixos-target \n".to_owned()),
            Reply::from("y\n".to_owned()),
            Reply::from(String::new()),
        ];

        let consents = replies.map(|reply| reply.consent("cymenixos-target"));

        assert_eq!(consents, [Consent::Refusal; 4]);
    }
}
