use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    Connection {
        address: String,
        description: String,
    },
    Transmission {
        description: String,
    },
    Reception {
        description: String,
    },
    Silence,
    Signature,
    Truncation {
        position: usize,
        length: usize,
    },
    Text {
        position: usize,
        description: String,
    },
    Magnitude {
        subject: String,
    },
    ControllerAbsence {
        controller_index: usize,
    },
    ModeAbsence {
        controller_index: usize,
        mode_index: usize,
    },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Connection {
                address,
                description,
            } => write!(formatter, "{address}: connection refused: {description}"),
            Self::Transmission { description } => {
                write!(formatter, "request not sent: {description}")
            }
            Self::Reception { description } => {
                write!(formatter, "no response: {description}")
            }
            Self::Silence => write!(formatter, "no response in time"),
            Self::Signature => write!(formatter, "response not an OpenRGB packet"),
            Self::Truncation { position, length } => write!(
                formatter,
                "response truncated at byte {position} of {length}"
            ),
            Self::Text {
                position,
                description,
            } => write!(
                formatter,
                "response text at byte {position} not UTF-8: {description}"
            ),
            Self::Magnitude { subject } => {
                write!(formatter, "{subject} outside the protocol range")
            }
            Self::ControllerAbsence { controller_index } => {
                write!(formatter, "no controller {controller_index}")
            }
            Self::ModeAbsence {
                controller_index,
                mode_index,
            } => write!(
                formatter,
                "controller {controller_index}: no mode {mode_index}"
            ),
        }
    }
}

impl core::error::Error for Error {}
