use core::fmt;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct Namespace {
    identifier_count: u64,
}

impl Layer for Namespace {
    type Layer = DomainLayer;
}

impl ValueObject for Namespace {}

impl From<u64> for Namespace {
    fn from(identifier_count: u64) -> Self {
        Self { identifier_count }
    }
}

impl Namespace {
    #[must_use]
    pub fn identifier_count(self) -> u64 {
        self.identifier_count
    }
}

impl fmt::Display for Namespace {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "{}", self.identifier_count)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_value_retains_its_count() {
        let count: u64 = 7;

        let value = Namespace::from(count);

        assert_eq!(value.identifier_count(), count);
        assert_eq!(value.to_string(), "7");
    }
}
