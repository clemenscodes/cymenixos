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
            Self::Target { description } => {
                write!(
                    formatter,
                    "the wrapper names no program to hand off to: {description}"
                )
            }
            Self::Session { description } => {
                write!(
                    formatter,
                    "the session variables cannot be read: {description}"
                )
            }
            Self::Capability { description } => {
                write!(
                    formatter,
                    "the capabilities cannot be handed on: {description}"
                )
            }
            Self::Replacement {
                program,
                description,
            } => write!(
                formatter,
                "the program {program} cannot be started: {description}"
            ),
        }
    }
}

impl core::error::Error for Error {}
