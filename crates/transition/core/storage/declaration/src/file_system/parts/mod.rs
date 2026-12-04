use domain_driven_design_core::layer::DomainLayer;
use domain_driven_design_core::layer::Layer;
use domain_driven_design_core::value_object::ValueObject;

use crate::mount_point::MountPoint;
use crate::replication::Replication;
use crate::tools::Tools;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct FileSystemParts {
    pub tools: Tools,
    pub mount_points: Vec<MountPoint>,
    pub replication: Replication,
}

impl Layer for FileSystemParts {
    type Layer = DomainLayer;
}

impl ValueObject for FileSystemParts {}
