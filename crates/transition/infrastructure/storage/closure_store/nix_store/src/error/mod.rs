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
    Input {
        invocation: String,
        description: String,
    },
    File {
        path: String,
        description: String,
    },
    StorePath {
        path: String,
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
            Self::Input {
                invocation,
                description,
            } => write!(formatter, "{invocation}: standard input: {description}"),
            Self::File { path, description } => write!(formatter, "{path}: {description}"),
            Self::StorePath { path } => write!(formatter, "{path}: no store path"),
        }
    }
}

impl core::error::Error for Error {}
