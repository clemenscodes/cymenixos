use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::device_path::DevicePath;
use crate::file_system::FileSystem;
use crate::layer_name::LayerName;
use crate::tools::Tools;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct VolumeParts {
    pub name: LayerName,
    pub device: DevicePath,
    pub tools: Tools,
    pub file_system: Option<FileSystem>,
}

impl Layer for VolumeParts {
    type Layer = DomainLayer;
}

impl ValueObject for VolumeParts {}
