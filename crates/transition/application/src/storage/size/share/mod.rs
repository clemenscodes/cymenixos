use core::fmt;

use transition_core_storage_size::share;

use crate::storage::size::value_error::ValueError;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct Share {
    share: share::Share,
}

impl Share {
    pub const WHOLE: Self = Self {
        share: share::Share::Whole,
    };
}

impl TryFrom<&str> for Share {
    type Error = ValueError;

    fn try_from(text: &str) -> Result<Self, Self::Error> {
        let share = share::Share::try_from(text)?;
        Ok(Self { share })
    }
}

impl fmt::Display for Share {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.share.fmt(formatter)
    }
}

impl From<Share> for share::Share {
    fn from(value: Share) -> Self {
        value.share
    }
}

impl From<share::Share> for Share {
    fn from(share: share::Share) -> Self {
        Self { share }
    }
}
