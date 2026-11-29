use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    ManualChange { path: String },
    ForeignEntry { path: String },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::ManualChange { path } => write!(
                formatter,
                "{path} is managed, and a person changed it by hand; resolve it in the configuration"
            ),
            Self::ForeignEntry { path } => write!(
                formatter,
                "{path} becomes managed, and a foreign entry is there; resolve it in the configuration"
            ),
        }
    }
}

impl core::error::Error for Error {}
