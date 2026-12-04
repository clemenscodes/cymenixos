use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    Start {
        invocation: String,
        description: String,
    },
    Status {
        invocation: String,
        status: String,
        standard_error: String,
    },
    Input {
        invocation: String,
        description: String,
    },
    Decode {
        invocation: String,
        description: String,
    },
    ByteCount {
        invocation: String,
        description: String,
    },
    Metadata {
        path: String,
        description: String,
    },
    DeviceKind {
        path: String,
    },
    SectorSize {
        path: String,
        description: String,
    },
    Position {
        node: String,
        description: String,
    },
    Identifier {
        node: String,
    },
    Designation {
        designation: String,
    },
    PartitionAbsence {
        disk: String,
        partition_position: u64,
    },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Start {
                invocation,
                description,
            } => write!(formatter, "{invocation}: {description}"),
            Self::Status {
                invocation,
                status,
                standard_error,
            } => write!(formatter, "{invocation}: status {status}: {standard_error}"),
            Self::Input {
                invocation,
                description,
            } => write!(formatter, "{invocation}: standard input: {description}"),
            Self::Decode {
                invocation,
                description,
            } => write!(
                formatter,
                "{invocation}: invalid partition table: {description}"
            ),
            Self::ByteCount {
                invocation,
                description,
            } => write!(formatter, "{invocation}: invalid byte count: {description}"),
            Self::Metadata { path, description } | Self::SectorSize { path, description } => {
                write!(formatter, "{path}: {description}")
            }
            Self::DeviceKind { path } => {
                write!(formatter, "{path}: neither a block device nor a file")
            }
            Self::Position { node, description } => {
                write!(formatter, "node {node} without a position: {description}")
            }
            Self::Identifier { node } => write!(formatter, "node {node} without a uuid"),
            Self::Designation { designation } => {
                write!(formatter, "no sfdisk label for a table {designation}")
            }
            Self::PartitionAbsence {
                disk,
                partition_position,
            } => write!(formatter, "{disk}: no partition {partition_position}"),
        }
    }
}

impl core::error::Error for Error {}
