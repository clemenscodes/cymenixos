use core::fmt;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct PartitionIndex {
    position: u64,
}

impl Layer for PartitionIndex {
    type Layer = DomainLayer;
}

impl ValueObject for PartitionIndex {}

impl From<u64> for PartitionIndex {
    fn from(position: u64) -> Self {
        Self { position }
    }
}

impl PartitionIndex {
    #[must_use]
    pub fn position(self) -> u64 {
        self.position
    }
}

impl fmt::Display for PartitionIndex {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "{}", self.position)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_value_retains_its_count() {
        let count: u64 = 7;

        let value = PartitionIndex::from(count);

        assert_eq!(value.position(), count);
        assert_eq!(value.to_string(), "7");
    }
}
