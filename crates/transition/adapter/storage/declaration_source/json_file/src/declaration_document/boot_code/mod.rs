use serde::Deserialize;
use transition_core_storage_declaration::boot_code::BootCode;
use transition_core_storage_declaration::boot_code::parts::BootCodeParts;
use transition_core_storage_declaration::mount_point::MountPoint;
use transition_core_storage_declaration::tool::Tool;
use transition_core_storage_declaration::tree_path::TreePath;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct BootCodeDocument {
    disk: Option<String>,
    efi_system: Option<String>,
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
            disk: disk.map(Tool::from),
            efi_system: efi_system.map(TreePath::from),
            boot_tree: boot_tree.map(TreePath::from),
            boot_mount_point: MountPoint::from(boot_mount_point),
        };
        Self::from(parts)
    }
}
