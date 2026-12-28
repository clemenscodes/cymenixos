use transition_core_storage_disk::sector_size;

use crate::storage::disk::value_error::ValueError;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct SectorSize {
    sector_size: sector_size::SectorSize,
}

impl TryFrom<u64> for SectorSize {
    type Error = ValueError;

    fn try_from(value: u64) -> Result<Self, Self::Error> {
        let sector_size = sector_size::SectorSize::try_from(value)?;
        Ok(Self { sector_size })
    }
}

impl SectorSize {
    #[must_use]
    pub fn byte_count(&self) -> u64 {
        self.sector_size.byte_count()
    }
}

impl From<SectorSize> for sector_size::SectorSize {
    fn from(value: SectorSize) -> Self {
        value.sector_size
    }
}

impl From<sector_size::SectorSize> for SectorSize {
    fn from(sector_size: sector_size::SectorSize) -> Self {
        Self { sector_size }
    }
}
