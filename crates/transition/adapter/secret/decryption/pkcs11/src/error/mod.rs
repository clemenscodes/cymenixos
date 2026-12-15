use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    VariableAbsence { variable: String },
    File { path: String, description: String },
    Stanza { description: String },
    Point { description: String },
    KeyUnwrapping { place: String },
    Token { place: String, description: String },
    TokenAbsence { place: String, cause: String },
    Pin { place: String, description: String },
    Decryption { path: String, description: String },
    Worker { place: String, description: String },
    Refusal { path: String, places: Vec<String> },
    Document { description: String },
    Identity { path: String, description: String },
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
            Self::KeyUnwrapping { place } => {
                write!(formatter, "pkcs11: {place}: file key not unwrapped")
            }
            Self::Token { place, description } => {
                write!(formatter, "pkcs11: {place}: {description}")
            }
            Self::TokenAbsence { place, cause } => write!(formatter, "pkcs11: {place}: {cause}"),
            Self::Pin { place, description } => {
                write!(formatter, "pkcs11: {place}: PIN: {description}")
            }
            Self::Decryption { path, description } => {
                write!(formatter, "pkcs11: {path}: {description}")
            }
            Self::Worker { place, description } => {
                write!(formatter, "pkcs11: worker of {place}: {description}")
            }
            Self::Document { description } => {
                write!(formatter, "pkcs11: document of sops: {description}")
            }
            Self::Identity { path, description } => {
                write!(formatter, "pkcs11: identity {path}: {description}")
            }
            Self::Refusal { path, places } => write!(
                formatter,
                "pkcs11: no card of {} decrypts {path}",
                places.join(", ")
            ),
        }
    }
}

impl core::error::Error for Error {}
