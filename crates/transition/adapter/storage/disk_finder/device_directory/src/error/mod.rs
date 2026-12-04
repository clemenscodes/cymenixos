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
    DiskAbsence {
        serial: String,
        directory: String,
    },
    PartitionAbsence {
        disk: String,
        partition_position: u64,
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
            Self::DiskAbsence { serial, directory } => {
                write!(formatter, "serial {serial}: no disk in {directory} (15s)")
            }
            Self::PartitionAbsence {
                disk,
                partition_position,
            } => write!(formatter, "{disk}: no partition {partition_position} (15s)"),
            Self::Name { path } => write!(formatter, "{path}: no device name"),
            Self::SectorCount { path, description } => {
                write!(formatter, "{path}: invalid sector count: {description}")
            }
        }
    }
}

impl core::error::Error for Error {}
