use domain_driven_design_application::layer::ApplicationLayer;
use domain_driven_design_application::layer::Layer;

use crate::storage::declaration::device_path::DevicePath;
use crate::storage::declaration::mount_point::MountPoint;
use crate::storage::declaration::tool::Tool;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub(crate) struct FileSystemMount {
    pub(crate) mount_point: MountPoint,
    pub(crate) tool: Tool,
    pub(crate) device: DevicePath,
}

impl Layer for FileSystemMount {
    type Layer = ApplicationLayer;
}
