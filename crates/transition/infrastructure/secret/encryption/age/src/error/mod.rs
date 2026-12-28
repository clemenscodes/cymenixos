use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Error {
    description: String,
}

impl From<String> for Error {
    fn from(description: String) -> Self {
        Self { description }
    }
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "age: {}", self.description)
    }
}

impl core::error::Error for Error {}

pub fn program_error(description: &impl ToString) -> Error {
    Error::from(description.to_string())
}
