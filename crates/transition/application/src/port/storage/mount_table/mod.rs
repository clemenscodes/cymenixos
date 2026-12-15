use transition_core_storage_declaration::device_path::DevicePath;

use crate::storage::mount_presence::MountPresence;
use domain_driven_design_core::port::DrivenPort;

pub trait MountTable: DrivenPort {
    type Error: core::error::Error;

    fn try_read_mount_presence(&self, path: &str) -> Result<MountPresence, Self::Error>;

    fn try_mount_system_partition(
        &self,
        device: &DevicePath,
        path: &str,
    ) -> Result<(), Self::Error>;

    fn try_bind_system_trees(&self, root: &str) -> Result<(), Self::Error>;

    fn try_unmount(&self, path: &str) -> Result<(), Self::Error>;

    fn try_unmount_tree(&self, path: &str) -> Result<(), Self::Error>;

    fn try_join_store(&self, root: &str) -> Result<(), Self::Error>;

    fn try_leave_store(&self) -> Result<(), Self::Error>;
}
