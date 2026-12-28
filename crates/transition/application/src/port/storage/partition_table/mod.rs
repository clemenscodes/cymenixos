use domain_driven_design_application::port::DrivenPort;

use crate::storage::arrangement::layout::Layout;
use crate::storage::declaration::device_path::DevicePath;
use crate::storage::declaration::partition_index::PartitionIndex;
use crate::storage::disk::Disk;
use crate::storage::disk::extent::Extent;
use crate::storage::inventory::Inventory;

pub trait PartitionTable: DrivenPort {
    type Error: core::error::Error;

    fn try_read_disk(&self, disk: &DevicePath) -> Result<Disk, Self::Error>;

    fn try_read_inventory(&self, disk: &DevicePath) -> Result<Inventory, Self::Error>;

    fn try_write_layout(&self, disk: &DevicePath, layout: &Layout) -> Result<(), Self::Error>;

    fn try_read_extent(
        &self,
        disk: &DevicePath,
        index: PartitionIndex,
    ) -> Result<Extent, Self::Error>;
}
