use crate::storage::declaration::device_path::DevicePath;
use crate::storage::declaration::mapper_name::MapperName;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct OpeningParts {
    pub mapper_name: MapperName,
    pub device: DevicePath,
}
