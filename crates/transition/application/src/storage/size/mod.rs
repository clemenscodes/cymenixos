pub mod quantity;
pub mod share;
pub mod value_error;

use core::fmt;

use transition_core_storage_size::size;

use crate::storage::size::quantity::Quantity;
use crate::storage::size::share::Share;
use crate::storage::size::value_error::ValueError;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Size {
    Amount { quantity: Quantity },
    Share { share: Share },
}

impl fmt::Display for Size {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Amount { quantity } => write!(formatter, "{quantity}"),
            Self::Share { share } => write!(formatter, "{share}"),
        }
    }
}

impl TryFrom<&str> for Size {
    type Error = ValueError;

    fn try_from(text: &str) -> Result<Self, Self::Error> {
        let size = size::Size::try_from(text)?;
        Ok(Self::from(size))
    }
}

impl From<Size> for size::Size {
    fn from(size: Size) -> Self {
        match size {
            Size::Amount { quantity } => Self::Amount {
                quantity: quantity.into(),
            },
            Size::Share { share } => Self::Share {
                share: share.into(),
            },
        }
    }
}

impl From<size::Size> for Size {
    fn from(size: size::Size) -> Self {
        match size {
            size::Size::Amount { quantity } => Self::Amount {
                quantity: quantity.into(),
            },
            size::Size::Share { share } => Self::Share {
                share: share.into(),
            },
        }
    }
}
