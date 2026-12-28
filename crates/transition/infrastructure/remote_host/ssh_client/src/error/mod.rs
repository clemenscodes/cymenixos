pub mod parts;

use core::fmt;

use transition_application::port::remote_host::answer_absence::AnswerAbsence;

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

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        let Self { path, description } = self;
        write!(formatter, "{path}: {description}")
    }
}

impl core::error::Error for Error {}

impl From<Error> for AnswerAbsence {
    fn from(error: Error) -> Self {
        let Error { path, description } = error;
        Self {
            program: path,
            report: description,
        }
    }
}
