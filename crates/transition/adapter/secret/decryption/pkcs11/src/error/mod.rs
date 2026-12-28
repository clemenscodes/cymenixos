use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    VariableAbsence {
        variable: String,
    },
    File {
        path: String,
        description: String,
    },
    Stanza {
        description: String,
    },
    Point {
        description: String,
    },
    KeyUnwrapping {
        location: String,
    },
    Token {
        location: String,
        description: String,
    },
    TokenAbsence {
        location: String,
        cause: String,
    },
    Pin {
        location: String,
        description: String,
    },
    Decryption {
        path: String,
        description: String,
    },
    Worker {
        location: String,
        description: String,
    },
    Refusal {
        path: String,
        locations: Vec<String>,
    },
    Document {
        description: String,
    },
    Identity {
        path: String,
        description: String,
    },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::VariableAbsence { variable } => {
                write!(formatter, "pkcs11: {variable} names nothing")
            }
            Self::File { path, description } => write!(formatter, "pkcs11: {path}: {description}"),
            Self::Stanza { description } => {
                write!(formatter, "pkcs11: stanza piv-p256: {description}")
            }
            Self::Point { description } => {
                write!(formatter, "pkcs11: point of P-256: {description}")
            }
            Self::KeyUnwrapping { location } => {
                write!(formatter, "pkcs11: {location}: file key not unwrapped")
            }
            Self::Token {
                location,
                description,
            } => {
                write!(formatter, "pkcs11: {location}: {description}")
            }
            Self::TokenAbsence { location, cause } => {
                write!(formatter, "pkcs11: {location}: {cause}")
            }
            Self::Pin {
                location,
                description,
            } => {
                write!(formatter, "pkcs11: {location}: PIN: {description}")
            }
            Self::Decryption { path, description } => {
                write!(formatter, "pkcs11: {path}: {description}")
            }
            Self::Worker {
                location,
                description,
            } => {
                write!(formatter, "pkcs11: worker of {location}: {description}")
            }
            Self::Document { description } => {
                write!(formatter, "pkcs11: document of sops: {description}")
            }
            Self::Identity { path, description } => {
                write!(formatter, "pkcs11: identity {path}: {description}")
            }
            Self::Refusal { path, locations } => write!(
                formatter,
                "pkcs11: no card of {} decrypts {path}",
                locations.join(", ")
            ),
        }
    }
}

impl core::error::Error for Error {}
