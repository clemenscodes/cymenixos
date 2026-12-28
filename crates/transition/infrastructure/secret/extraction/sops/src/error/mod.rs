use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Error {
    File { path: String, description: String },
    Key { path: String, length: usize },
    Document { description: String },
    Metadata { field: String, description: String },
    Value { path: String, description: String },
    Opening { path: String },
    Digest,
    Absence { name: String },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::File { path, description } => write!(formatter, "sops: {path}: {description}"),
            Self::Key { path, length } => {
                write!(formatter, "sops: key {path}: {length} bytes, not 32")
            }
            Self::Document { description } => write!(formatter, "sops: document: {description}"),
            Self::Metadata { field, description } => {
                write!(formatter, "sops: metadata sops.{field}: {description}")
            }
            Self::Value { path, description } => {
                write!(formatter, "sops: value {path}: {description}")
            }
            Self::Opening { path } => write!(
                formatter,
                "sops: value {path}: the key opens nothing, or the value was changed"
            ),
            Self::Digest => write!(
                formatter,
                "sops: the digest of the values differs from sops.mac, so a value was changed, \
                 added or removed"
            ),
            Self::Absence { name } => write!(formatter, "sops: no value {name}"),
        }
    }
}

impl core::error::Error for Error {}
