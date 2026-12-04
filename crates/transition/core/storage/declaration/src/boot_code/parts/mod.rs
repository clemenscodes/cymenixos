use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::mount_point::MountPoint;
use crate::tool::Tool;
use crate::tree_path::TreePath;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct BootCodeParts {
    pub disk: Option<Tool>,
    pub efi_system: Option<TreePath>,
    pub boot_tree: Option<TreePath>,
    pub boot_mount_point: MountPoint,
}

impl Layer for BootCodeParts {
    type Layer = DomainLayer;
}

impl ValueObject for BootCodeParts {}
