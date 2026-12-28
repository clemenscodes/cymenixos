pub mod parts;

use core::fmt;

use parts::ErrorParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Error {
    invocation: String,
    description: String,
}

impl From<ErrorParts> for Error {
    fn from(parts: ErrorParts) -> Self {
        let ErrorParts {
            invocation,
            description,
        } = parts;
        Self {
            invocation,
            description,
        }
    }
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "{}: {}", self.invocation, self.description)
    }
}

impl core::error::Error for Error {}
