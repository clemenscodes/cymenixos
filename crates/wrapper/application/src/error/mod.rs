use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    Target {
        description: String,
    },
    Session {
        description: String,
    },
    Capability {
        description: String,
    },
    Replacement {
        program: String,
        description: String,
    },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Target { description } => write!(formatter, "no target: {description}"),
            Self::Session { description } => {
                write!(formatter, "session variables: {description}")
            }
            Self::Capability { description } => write!(formatter, "capabilities: {description}"),
            Self::Replacement {
                program,
                description,
            } => write!(formatter, "exec {program} failed: {description}"),
        }
    }
}

impl core::error::Error for Error {}
