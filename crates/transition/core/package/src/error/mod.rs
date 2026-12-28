use alloc::string::String;
use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    LocationExcess { location: String, length: usize },
    DigestForm { text: String },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::LocationExcess { location, length } => {
                write!(
                    formatter,
                    "package location {location}: longer than {length} bytes"
                )
            }
            Self::DigestForm { text } => {
                write!(
                    formatter,
                    "package digest {text}: not 32 characters of base32"
                )
            }
        }
    }
}

impl core::error::Error for Error {}
