use alloc::string::String;
use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    ModeNotOctal { text: String },
    ModeExcess { text: String },
    UnknownCapability { text: String, name: String },
    MalformedCapabilityText { text: String, clause: String },
    PartialEffectiveCapabilities { text: String },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::ModeNotOctal { text } => write!(formatter, "mode {text}: not octal"),
            Self::ModeExcess { text } => write!(formatter, "mode {text}: above 7777"),
            Self::UnknownCapability { text, name } => {
                write!(formatter, "capabilities {text}: unknown capability {name}")
            }
            Self::MalformedCapabilityText { text, clause } => {
                write!(formatter, "capabilities {text}: invalid clause {clause}")
            }
            Self::PartialEffectiveCapabilities { text } => write!(
                formatter,
                "capabilities {text}: effective flag on some capabilities only"
            ),
        }
    }
}

impl core::error::Error for Error {}
