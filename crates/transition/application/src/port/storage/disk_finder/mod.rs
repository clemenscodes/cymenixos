use domain_driven_design_core::port::DrivenPort;
use transition_core_storage_declaration::device_path::DevicePath;
use transition_core_storage_declaration::disk_declaration::DiskDeclaration;
use transition_core_storage_declaration::partition_index::PartitionIndex;

use crate::storage::device_presence::DevicePresence;

pub trait DiskFinder: DrivenPort {
    type Error: core::error::Error;

    fn try_find_disk(&self, disk: &DiskDeclaration) -> Result<DevicePath, Self::Error>;

    fn try_read_partition_presence(
        &self,
        disk: &DevicePath,
        index: PartitionIndex,
    ) -> Result<DevicePresence, Self::Error>;

    fn try_find_partition(
        &self,
        disk: &DevicePath,
        index: PartitionIndex,
    ) -> Result<DevicePath, Self::Error>;

    fn try_read_device_presence(&self, device: &DevicePath) -> Result<DevicePresence, Self::Error>;

    fn try_read_sector_count(&self, device: &DevicePath) -> Result<u64, Self::Error>;
}
