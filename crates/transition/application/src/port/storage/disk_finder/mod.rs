pub mod search_outcome;

use domain_driven_design_application::port::DrivenPort;

use crate::storage::declaration::device_path::DevicePath;
use crate::storage::declaration::disk_declaration::DiskDeclaration;
use crate::storage::declaration::partition_index::PartitionIndex;
use crate::storage::device_presence::DevicePresence;
use search_outcome::SearchOutcome;

pub trait DiskFinder: DrivenPort {
    type Error: core::error::Error;

    fn try_find_disk(&self, disk: &DiskDeclaration) -> Result<SearchOutcome, Self::Error>;

    fn try_read_partition_presence(
        &self,
        disk: &DevicePath,
        index: PartitionIndex,
    ) -> Result<DevicePresence, Self::Error>;

    fn try_find_partition(
        &self,
        disk: &DevicePath,
        index: PartitionIndex,
    ) -> Result<SearchOutcome, Self::Error>;

    fn try_read_device_presence(&self, device: &DevicePath) -> Result<DevicePresence, Self::Error>;

    fn try_read_sector_count(&self, device: &DevicePath) -> Result<u64, Self::Error>;
}
