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
            Self::ModeNotOctal { text } => {
                write!(formatter, "the mode {text} is not written in octal digits")
            }
            Self::ModeExcess { text } => {
                write!(formatter, "the mode {text} exceeds 7777 in octal")
            }
            Self::UnknownCapability { text, name } => {
                write!(
                    formatter,
                    "the capabilities {text} name {name}, which is no capability"
                )
            }
            Self::MalformedCapabilityText { text, clause } => {
                write!(
                    formatter,
                    "the capabilities {text} are not written as cap_from_text reads them, in the clause {clause}"
                )
            }
            Self::PartialEffectiveCapabilities { text } => {
                write!(
                    formatter,
                    "the capabilities {text} raise some permitted or inheritable capabilities into the effective set and others not, and a file raises all or none"
                )
            }
        }
    }
}

impl core::error::Error for Error {}
