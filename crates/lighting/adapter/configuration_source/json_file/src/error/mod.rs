use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    Read { path: String, description: String },
    Decode { path: String, description: String },
    Value { path: String, description: String },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Read { path, description } | Self::Value { path, description } => {
                write!(formatter, "{path}: {description}")
            }
            Self::Decode { path, description } => {
                write!(formatter, "{path}: invalid configuration: {description}")
            }
        }
    }
}

impl core::error::Error for Error {}
