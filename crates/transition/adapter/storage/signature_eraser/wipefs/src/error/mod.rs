use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    Start {
        invocation: String,
        description: String,
    },
    Status {
        invocation: String,
        status: String,
        standard_error: String,
    },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Start {
                invocation,
                description,
            } => write!(formatter, "{invocation}: {description}"),
            Self::Status {
                invocation,
                status,
                standard_error,
            } => write!(formatter, "{invocation}: status {status}: {standard_error}"),
        }
    }
}

impl core::error::Error for Error {}
