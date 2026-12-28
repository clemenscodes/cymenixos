mod disk_code;
mod system_code;

use serde::Deserialize;
use transition_application::storage::declaration::boot_code::BootCode;
use transition_application::storage::declaration::boot_code::disk_code::DiskCode;
use transition_application::storage::declaration::boot_code::parts::BootCodeParts;
use transition_application::storage::declaration::boot_code::system_code::SystemCode;
use transition_application::storage::declaration::mount_point::MountPoint;
use transition_application::storage::declaration::tree_path::TreePath;

use disk_code::DiskCodeDocument;
use system_code::SystemCodeDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct BootCodeDocument {
    disk: Option<DiskCodeDocument>,
    efi_system: Option<SystemCodeDocument>,
    boot_tree: Option<String>,
    boot_mount_point: String,
}

impl From<BootCodeDocument> for BootCode {
    fn from(document: BootCodeDocument) -> Self {
        let BootCodeDocument {
            disk,
            efi_system,
            boot_tree,
            boot_mount_point,
        } = document;
        let parts = BootCodeParts {
            disk: disk.map(DiskCode::from),
            efi_system: efi_system.map(SystemCode::from),
            boot_tree: boot_tree.map(TreePath::from),
            boot_mount_point: MountPoint::from(boot_mount_point),
        };
        Self::from(parts)
    }
}
