use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ValueError {
    error: transition_core_storage_disk::Error,
}

impl From<transition_core_storage_disk::Error> for ValueError {
    fn from(error: transition_core_storage_disk::Error) -> Self {
        Self { error }
    }
}

impl fmt::Display for ValueError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.error.fmt(formatter)
    }
}

impl core::error::Error for ValueError {}
