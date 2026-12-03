use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    Configuration { description: String },
    State { description: String },
    Brightness { description: String },
    Controllers { description: String },
    Request { description: String },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Configuration { description } => {
                write!(formatter, "configuration: {description}")
            }
            Self::State { description } => write!(formatter, "state: {description}"),
            Self::Brightness { description } => write!(formatter, "{description}"),
            Self::Controllers { description } => {
                write!(formatter, "controllers unreadable: {description}")
            }
            Self::Request { description } => {
                write!(formatter, "request refused: {description}")
            }
        }
    }
}

impl core::error::Error for Error {}
