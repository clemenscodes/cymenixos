pub mod parts;

use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::mount_point::MountPoint;
use crate::tool::Tool;
use crate::tree_path::TreePath;
use parts::BootCodeParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct BootCode {
    disk: Option<Tool>,
    efi_system: Option<TreePath>,
    boot_tree: Option<TreePath>,
    boot_mount_point: MountPoint,
}

impl Layer for BootCode {
    type Layer = DomainLayer;
}

impl ValueObject for BootCode {}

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
    pub fn maybe_disk(&self) -> Option<&Tool> {
        self.disk.as_ref()
    }

    #[must_use]
    pub fn maybe_efi_system(&self) -> Option<&TreePath> {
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

    #[test]
    fn the_boot_code_names_its_programs_and_the_mount_point_of_its_boot_files() {
        let parts = BootCodeParts {
            disk: None,
            efi_system: Some(TreePath::from("/nix/store/a-grub-efi-system-tree")),
            boot_tree: None,
            boot_mount_point: MountPoint::from("/boot"),
        };

        let boot_code = BootCode::from(parts);

        assert_eq!(boot_code.maybe_disk(), None);
        assert_eq!(
            boot_code.maybe_efi_system(),
            Some(&TreePath::from("/nix/store/a-grub-efi-system-tree"))
        );
        assert_eq!(boot_code.boot_mount_point(), &MountPoint::from("/boot"));
    }
}
