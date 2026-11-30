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
            } => write!(formatter, "{address} refuses a connection: {description}"),
            Self::Transmission { description } => {
                write!(
                    formatter,
                    "a request does not reach the server: {description}"
                )
            }
            Self::Reception { description } => {
                write!(formatter, "the server sends no response: {description}")
            }
            Self::Silence => write!(formatter, "the server sends no response in time"),
            Self::Signature => write!(
                formatter,
                "a response of the server is no packet of OpenRGB"
            ),
            Self::Truncation { position, length } => write!(
                formatter,
                "a response ends at byte {position}, before the {length} bytes it announces"
            ),
            Self::Text { position } => {
                write!(
                    formatter,
                    "the text at byte {position} of a response is no UTF-8"
                )
            }
            Self::Magnitude { subject } => {
                write!(formatter, "{subject} exceeds the range of the protocol")
            }
            Self::ControllerAbsence { controller_index } => {
                write!(
                    formatter,
                    "the server knows no controller {controller_index}"
                )
            }
            Self::ModeAbsence {
                controller_index,
                mode_index,
            } => write!(
                formatter,
                "the controller {controller_index} has no mode {mode_index}"
            ),
        }
    }
}

impl core::error::Error for Error {}
