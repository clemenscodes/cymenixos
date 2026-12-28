use serde::Deserialize;
use transition_application::storage::declaration::replication::Replication;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum ReplicationDocument {
    First,
    Every,
}

impl From<ReplicationDocument> for Replication {
    fn from(document: ReplicationDocument) -> Self {
        match document {
            ReplicationDocument::First => Self::First,
            ReplicationDocument::Every => Self::Every,
        }
    }
}
