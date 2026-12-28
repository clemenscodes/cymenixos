use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

pub mod parts;

use transition_core_storage_size::quantity::Quantity;

use crate::sector_size::SectorSize;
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

impl From<Disk> for DiskParts {
    fn from(disk: Disk) -> Self {
        let Disk {
            capacity,
            sector_size,
        } = disk;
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

impl Layer for Disk {
    type Layer = DomainLayer;
}

impl ValueObject for Disk {}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::Error;

    #[test]
    fn a_disk_counts_its_whole_sectors() -> Result<(), Error> {
        let sector_size = SectorSize::try_from(4096)?;
        let parts = DiskParts {
            capacity: Quantity::from(4096 * 10 + 100),
            sector_size,
        };

        let disk = Disk::from(parts);

        assert_eq!(disk.sector_count(), 10);
        Ok(())
    }
}
