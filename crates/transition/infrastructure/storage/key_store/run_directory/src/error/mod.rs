use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    Directory { path: String, description: String },
    Randomness { path: String, description: String },
    Draft { path: String, description: String },
    Key { path: String, description: String },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Directory { path, description }
            | Self::Randomness { path, description }
            | Self::Draft { path, description }
            | Self::Key { path, description } => write!(formatter, "{path}: {description}"),
        }
    }
}

impl core::error::Error for Error {}
