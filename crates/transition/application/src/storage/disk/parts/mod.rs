use crate::storage::disk::sector_size::SectorSize;
use crate::storage::size::quantity::Quantity;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct DiskParts {
    pub capacity: Quantity,
    pub sector_size: SectorSize,
}
