use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    PlaceExcess { place: String, length: usize },
    DigestForm { text: String },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::PlaceExcess { place, length } => {
                write!(
                    formatter,
                    "package place {place}: longer than {length} bytes"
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
