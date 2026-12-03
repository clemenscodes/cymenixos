pub mod parts;

use core::fmt;

use parts::ErrorParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Error {
    program: String,
    description: String,
}

impl From<ErrorParts> for Error {
    fn from(parts: ErrorParts) -> Self {
        let ErrorParts {
            program,
            description,
        } = parts;
        Self {
            program,
            description,
        }
    }
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        let Self {
            program,
            description,
        } = self;
        write!(formatter, "{program}: {description}")
    }
}

impl core::error::Error for Error {}
