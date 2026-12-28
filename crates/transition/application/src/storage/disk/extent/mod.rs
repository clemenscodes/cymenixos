use transition_core_storage_disk::extent;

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

impl From<Extent> for extent::Extent {
    fn from(extent: Extent) -> Self {
        let Extent {
            start,
            sector_count,
        } = extent;
        Self::from(extent::parts::ExtentParts {
            start,
            sector_count,
        })
    }
}

impl From<extent::Extent> for Extent {
    fn from(extent: extent::Extent) -> Self {
        let extent::parts::ExtentParts {
            start,
            sector_count,
        } = extent.into();
        Self {
            start,
            sector_count,
        }
    }
}
