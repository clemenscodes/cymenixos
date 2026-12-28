use crate::storage::declaration::container::Container;
use crate::storage::declaration::device_path::DevicePath;
use crate::storage::declaration::layer_name::LayerName;
use crate::storage::declaration::tools::Tools;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct VolumeParts {
    pub name: LayerName,
    pub device: DevicePath,
    pub tools: Tools,
    pub container: Container,
}
