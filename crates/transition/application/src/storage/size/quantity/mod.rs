use core::fmt;

use transition_core_storage_size::quantity;

use crate::storage::size::value_error::ValueError;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct Quantity {
    quantity: quantity::Quantity,
}

impl From<u64> for Quantity {
    fn from(value: u64) -> Self {
        let quantity = quantity::Quantity::from(value);
        Self { quantity }
    }
}

impl TryFrom<&str> for Quantity {
    type Error = ValueError;

    fn try_from(text: &str) -> Result<Self, Self::Error> {
        let quantity = quantity::Quantity::try_from(text)?;
        Ok(Self { quantity })
    }
}

impl Quantity {
    #[must_use]
    pub fn byte_count(&self) -> u64 {
        self.quantity.byte_count()
    }
}

impl fmt::Display for Quantity {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        self.quantity.fmt(formatter)
    }
}

impl From<Quantity> for quantity::Quantity {
    fn from(value: Quantity) -> Self {
        value.quantity
    }
}

impl From<quantity::Quantity> for Quantity {
    fn from(quantity: quantity::Quantity) -> Self {
        Self { quantity }
    }
}
