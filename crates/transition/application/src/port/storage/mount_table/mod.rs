use domain_driven_design_application::port::DrivenPort;

use crate::storage::declaration::device_path::DevicePath;
use crate::storage::mount_presence::MountPresence;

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
