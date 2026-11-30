use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    DirectoryAbsence,
    Read { path: String, description: String },
    Decode { path: String, description: String },
    Write { path: String, description: String },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::DirectoryAbsence => write!(
                formatter,
                "neither XDG_STATE_HOME nor HOME names the state directory of the account"
            ),
            Self::Read { path, description } => {
                write!(formatter, "{path} cannot be read: {description}")
            }
            Self::Decode { path, description } => {
                write!(
                    formatter,
                    "{path} is no state of the lighting: {description}"
                )
            }
            Self::Write { path, description } => {
                write!(formatter, "{path} cannot be written: {description}")
            }
        }
    }
}

impl core::error::Error for Error {}
