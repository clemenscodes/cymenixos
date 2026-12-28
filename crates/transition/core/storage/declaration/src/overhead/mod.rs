use core::fmt;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct Overhead {
    byte_count: u64,
}

impl Layer for Overhead {
    type Layer = DomainLayer;
}

impl ValueObject for Overhead {}

impl From<u64> for Overhead {
    fn from(byte_count: u64) -> Self {
        Self { byte_count }
    }
}

impl Overhead {
    #[must_use]
    pub fn byte_count(self) -> u64 {
        self.byte_count
    }
}

impl fmt::Display for Overhead {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "{}", self.byte_count)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_value_retains_its_count() {
        let count: u64 = 7;

        let value = Overhead::from(count);

        assert_eq!(value.byte_count(), count);
        assert_eq!(value.to_string(), "7");
    }
}
