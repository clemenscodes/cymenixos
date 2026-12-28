use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    Read {
        path: String,
        description: String,
    },
    Ambiguity {
        serial: String,
        devices: Vec<String>,
    },
    Name {
        path: String,
    },
    SectorCount {
        path: String,
        description: String,
    },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Read { path, description } => write!(formatter, "{path}: {description}"),
            Self::Ambiguity { serial, devices } => {
                let device_list = devices.join(", ");
                write!(formatter, "serial {serial}: several disks: {device_list}")
            }
            Self::Name { path } => write!(formatter, "{path}: no device name"),
            Self::SectorCount { path, description } => {
                write!(formatter, "{path}: invalid sector count: {description}")
            }
        }
    }
}

impl core::error::Error for Error {}
