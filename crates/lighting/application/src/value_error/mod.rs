use core::fmt;

use lighting_core_lighting as lighting;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ValueError {
    error: lighting::Error,
}

impl From<lighting::Error> for ValueError {
    fn from(error: lighting::Error) -> Self {
        Self { error }
    }
}

impl fmt::Display for ValueError {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.error.fmt(formatter)
    }
}

impl core::error::Error for ValueError {}
