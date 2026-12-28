use crate::storage::declaration::mount_point::MountPoint;
use crate::storage::declaration::replication::Replication;
use crate::storage::declaration::tools::Tools;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct FileSystemParts {
    pub tools: Tools,
    pub mount_points: Vec<MountPoint>,
    pub replication: Replication,
}
