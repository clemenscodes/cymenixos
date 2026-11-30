use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    Configuration { description: String },
    State { description: String },
    Brightness { description: String },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Configuration { description } => {
                write!(formatter, "the configuration cannot be read: {description}")
            }
            Self::State { description } => {
                write!(
                    formatter,
                    "the state of the lighting is unreachable: {description}"
                )
            }
            Self::Brightness { description } => {
                write!(formatter, "the brightness cannot change: {description}")
            }
        }
    }
}

impl core::error::Error for Error {}
