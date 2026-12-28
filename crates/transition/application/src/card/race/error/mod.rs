use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum CardRaceError {
    Reader { description: String },
    Passphrase { description: String },
    Cards { descriptions: Vec<String> },
    AnswerAbsence { locations: String },
    CredentialAbsence { relying_party: String },
    Decision,
}

impl fmt::Display for CardRaceError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Reader { description } => write!(formatter, "{description}"),
            Self::Passphrase { description } => write!(formatter, "pinentry: {description}"),
            Self::Cards { descriptions } => {
                write!(formatter, "fido2: {}", descriptions.join("; "))
            }
            Self::AnswerAbsence { locations } => {
                write!(formatter, "fido2: no card answered: {locations}")
            }
            Self::CredentialAbsence { relying_party } => write!(
                formatter,
                "fido2: no card retains a credential of {relying_party}"
            ),
            Self::Decision => write!(formatter, "fido2: another card answered"),
        }
    }
}

impl core::error::Error for CardRaceError {}

pub(crate) fn reader_error(error: &impl ToString) -> CardRaceError {
    CardRaceError::Reader {
        description: error.to_string(),
    }
}
