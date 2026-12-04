use domain_driven_design_core::port::DrivenPort;
use transition_core_storage_declaration::device_path::DevicePath;
use transition_core_storage_declaration::partition_number::PartitionNumber;
use transition_core_storage_disk::disk::Disk;
use transition_core_storage_disk::extent::Extent;
use transition_core_storage_inventory::inventory::Inventory;
use transition_core_storage_placement::layout::Layout;

pub trait PartitionTable: DrivenPort {
    type Error: core::error::Error;

    fn try_read_disk(&self, disk: &DevicePath) -> Result<Disk, Self::Error>;

    fn try_read_inventory(&self, disk: &DevicePath) -> Result<Inventory, Self::Error>;

    fn try_write_layout(&self, disk: &DevicePath, layout: &Layout) -> Result<(), Self::Error>;

    fn try_read_extent(
        &self,
        disk: &DevicePath,
        number: PartitionNumber,
    ) -> Result<Extent, Self::Error>;
}
