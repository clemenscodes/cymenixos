use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

pub mod parts;

use parts::ExtentParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct Extent {
    start: u64,
    sector_count: u64,
}

impl From<ExtentParts> for Extent {
    fn from(parts: ExtentParts) -> Self {
        let ExtentParts {
            start,
            sector_count,
        } = parts;
        Self {
            start,
            sector_count,
        }
    }
}

impl From<Extent> for ExtentParts {
    fn from(extent: Extent) -> Self {
        let Extent {
            start,
            sector_count,
        } = extent;
        Self {
            start,
            sector_count,
        }
    }
}

impl Extent {
    #[must_use]
    pub fn start(self) -> u64 {
        self.start
    }

    #[must_use]
    pub fn sector_count(self) -> u64 {
        self.sector_count
    }

    #[must_use]
    pub fn end(self) -> u64 {
        self.start.saturating_add(self.sector_count)
    }
}

impl Layer for Extent {
    type Layer = DomainLayer;
}

impl ValueObject for Extent {}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn an_extent_ends_at_the_sector_after_its_last() {
        let parts = ExtentParts {
            start: 2048,
            sector_count: 2048,
        };

        let extent = Extent::from(parts);

        assert_eq!(extent.end(), 4096);
    }
}
