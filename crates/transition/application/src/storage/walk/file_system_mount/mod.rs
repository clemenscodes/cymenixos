use domain_driven_design_core::layer::ApplicationLayer;
use domain_driven_design_core::layer::Layer;
use transition_core_storage_declaration::device_path::DevicePath;
use transition_core_storage_declaration::mount_point::MountPoint;
use transition_core_storage_declaration::tool::Tool;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub(crate) struct FileSystemMount {
    pub(crate) mount_point: MountPoint,
    pub(crate) tool: Tool,
    pub(crate) device: DevicePath,
}

impl Layer for FileSystemMount {
    type Layer = ApplicationLayer;
}
