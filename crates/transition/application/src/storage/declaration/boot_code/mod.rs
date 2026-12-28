pub mod disk_code;
pub mod parts;
pub mod system_code;

use crate::storage::declaration::mount_point::MountPoint;
use crate::storage::declaration::tree_path::TreePath;
use disk_code::DiskCode;
use parts::BootCodeParts;
use system_code::SystemCode;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct BootCode {
    disk: Option<DiskCode>,
    efi_system: Option<SystemCode>,
    boot_tree: Option<TreePath>,
    boot_mount_point: MountPoint,
}

impl From<BootCodeParts> for BootCode {
    fn from(parts: BootCodeParts) -> Self {
        let BootCodeParts {
            disk,
            efi_system,
            boot_tree,
            boot_mount_point,
        } = parts;
        Self {
            disk,
            efi_system,
            boot_tree,
            boot_mount_point,
        }
    }
}

impl BootCode {
    #[must_use]
    pub fn maybe_disk(&self) -> Option<&DiskCode> {
        self.disk.as_ref()
    }

    #[must_use]
    pub fn maybe_efi_system(&self) -> Option<&SystemCode> {
        self.efi_system.as_ref()
    }

    #[must_use]
    pub fn maybe_boot_tree(&self) -> Option<&TreePath> {
        self.boot_tree.as_ref()
    }

    #[must_use]
    pub fn boot_mount_point(&self) -> &MountPoint {
        &self.boot_mount_point
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    use crate::storage::declaration::layer_name::LayerName;
    use crate::storage::declaration::pool_name::PoolName;
    use system_code::parts::SystemCodeParts;

    #[test]
    fn the_boot_code_names_its_programs_and_the_mount_point_of_its_boot_files() {
        let system_parts = SystemCodeParts {
            tree: TreePath::from("/nix/store/a-grub-efi-system-tree"),
            pool: PoolName::from("system"),
            partition: LayerName::from("efi"),
        };
        let system_code = SystemCode::from(system_parts);
        let parts = BootCodeParts {
            disk: None,
            efi_system: Some(system_code.clone()),
            boot_tree: None,
            boot_mount_point: MountPoint::from("/boot"),
        };

        let boot_code = BootCode::from(parts);

        assert_eq!(boot_code.maybe_disk(), None);
        assert_eq!(boot_code.maybe_efi_system(), Some(&system_code));
        assert_eq!(boot_code.boot_mount_point(), &MountPoint::from("/boot"));
    }
}
