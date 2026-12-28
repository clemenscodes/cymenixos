use core::fmt;

use transition_core_entry::mode;

use crate::entry::value_error::ValueError;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct Mode {
    mode: mode::Mode,
}

impl From<u32> for Mode {
    fn from(value: u32) -> Self {
        let mode = mode::Mode::from(value);
        Self { mode }
    }
}

impl TryFrom<&str> for Mode {
    type Error = ValueError;

    fn try_from(text: &str) -> Result<Self, Self::Error> {
        let mode = mode::Mode::try_from(text)?;
        Ok(Self { mode })
    }
}

impl Mode {
    #[must_use]
    pub fn value(&self) -> u32 {
        self.mode.value()
    }
}

impl fmt::Display for Mode {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.mode.fmt(formatter)
    }
}

impl From<Mode> for mode::Mode {
    fn from(value: Mode) -> Self {
        value.mode
    }
}

impl From<mode::Mode> for Mode {
    fn from(mode: mode::Mode) -> Self {
        Self { mode }
    }
}
