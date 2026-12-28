use crate::storage::declaration::boot_code::disk_code::DiskCode;
use crate::storage::declaration::boot_code::system_code::SystemCode;
use crate::storage::declaration::mount_point::MountPoint;
use crate::storage::declaration::tree_path::TreePath;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct BootCodeParts {
    pub disk: Option<DiskCode>,
    pub efi_system: Option<SystemCode>,
    pub boot_tree: Option<TreePath>,
    pub boot_mount_point: MountPoint,
}
