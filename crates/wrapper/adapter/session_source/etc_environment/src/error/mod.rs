pub mod parts;

use core::fmt;

use parts::ErrorParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Error {
    path: String,
    description: String,
}

impl From<ErrorParts> for Error {
    fn from(parts: ErrorParts) -> Self {
        let ErrorParts { path, description } = parts;
        Self { path, description }
    }
}

impl Error {
    #[must_use]
    pub fn path(&self) -> &str {
        &self.path
    }

    #[must_use]
    pub fn description(&self) -> &str {
        &self.description
    }
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        let Self { path, description } = self;
        write!(formatter, "{path}: {description}")
    }
}

impl core::error::Error for Error {}
