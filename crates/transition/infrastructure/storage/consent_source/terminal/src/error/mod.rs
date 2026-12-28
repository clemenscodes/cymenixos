use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    Prompt { description: String },
    Reply { description: String },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Prompt { description } => write!(formatter, "standard error: {description}"),
            Self::Reply { description } => write!(formatter, "standard input: {description}"),
        }
    }
}

impl core::error::Error for Error {}
