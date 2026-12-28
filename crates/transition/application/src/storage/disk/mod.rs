pub mod extent;
pub mod parts;
pub mod sector_size;
pub mod value_error;

use transition_core_storage_disk::disk;

use crate::storage::disk::sector_size::SectorSize;
use crate::storage::size::quantity::Quantity;
use parts::DiskParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct Disk {
    capacity: Quantity,
    sector_size: SectorSize,
}

impl From<DiskParts> for Disk {
    fn from(parts: DiskParts) -> Self {
        let DiskParts {
            capacity,
            sector_size,
        } = parts;
        Self {
            capacity,
            sector_size,
        }
    }
}

impl Disk {
    #[must_use]
    pub fn capacity(self) -> Quantity {
        self.capacity
    }

    #[must_use]
    pub fn sector_size(self) -> SectorSize {
        self.sector_size
    }

    #[must_use]
    pub fn sector_count(self) -> u64 {
        let sector_byte_count = self.sector_size.byte_count();
        self.capacity.byte_count() / sector_byte_count
    }
}

impl From<Disk> for disk::Disk {
    fn from(disk: Disk) -> Self {
        let Disk {
            capacity,
            sector_size,
        } = disk;
        Self::from(disk::parts::DiskParts {
            capacity: capacity.into(),
            sector_size: sector_size.into(),
        })
    }
}

impl From<disk::Disk> for Disk {
    fn from(disk: disk::Disk) -> Self {
        let disk::parts::DiskParts {
            capacity,
            sector_size,
        } = disk.into();
        Self {
            capacity: capacity.into(),
            sector_size: sector_size.into(),
        }
    }
}
