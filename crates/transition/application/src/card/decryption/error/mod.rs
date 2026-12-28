use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum CardDecryptionError {
    Reader {
        description: String,
    },
    Pin {
        location: String,
        description: String,
    },
    KeyAbsence {
        location: String,
        subject: String,
    },
    AnswerAbsence,
    Refusal {
        purpose: String,
        locations: Vec<String>,
    },
    PlaintextCount {
        purpose: String,
        plaintext_count: usize,
        file_count: usize,
    },
}

impl fmt::Display for CardDecryptionError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Reader { description } => write!(formatter, "{description}"),
            Self::Pin {
                location,
                description,
            } => write!(formatter, "pkcs11: {location}: PIN: {description}"),
            Self::KeyAbsence { location, subject } => {
                write!(formatter, "pkcs11: {location}: no key of {subject}")
            }
            Self::AnswerAbsence => {
                write!(formatter, "pkcs11: the race of the cards: no card answered")
            }
            Self::Refusal { purpose, locations } => write!(
                formatter,
                "pkcs11: no card of {} decrypts {purpose}",
                locations.join(", ")
            ),
            Self::PlaintextCount {
                purpose,
                plaintext_count,
                file_count,
            } => write!(
                formatter,
                "pkcs11: {purpose}: {plaintext_count} plaintexts for {file_count} files"
            ),
        }
    }
}

impl core::error::Error for CardDecryptionError {}

pub(crate) fn reader_error(error: &impl ToString) -> CardDecryptionError {
    CardDecryptionError::Reader {
        description: error.to_string(),
    }
}
