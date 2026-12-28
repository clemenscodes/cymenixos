use serde::Deserialize;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum PreservationDocument {
    Creation,
    Foreign,
}
