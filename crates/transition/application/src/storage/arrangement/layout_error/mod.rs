use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct LayoutError {
    error: transition_core_storage_arrangement::Error,
}

impl From<transition_core_storage_arrangement::Error> for LayoutError {
    fn from(error: transition_core_storage_arrangement::Error) -> Self {
        Self { error }
    }
}

impl fmt::Display for LayoutError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.error.fmt(formatter)
    }
}

impl core::error::Error for LayoutError {}
