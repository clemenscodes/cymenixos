use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    Read {
        path: String,
        description: String,
    },
    Decode {
        path: String,
        description: String,
    },
    Size {
        partition_name: String,
        description: String,
    },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Read { path, description } => write!(formatter, "{path}: {description}"),
            Self::Decode { path, description } => {
                write!(formatter, "{path}: invalid declaration: {description}")
            }
            Self::Size {
                partition_name,
                description,
            } => write!(formatter, "partition {partition_name}: {description}"),
        }
    }
}

impl core::error::Error for Error {}
