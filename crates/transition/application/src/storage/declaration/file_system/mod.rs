pub mod parts;

use crate::storage::declaration::mount_point::MountPoint;
use crate::storage::declaration::replication::Replication;
use crate::storage::declaration::tools::Tools;
use parts::FileSystemParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct FileSystem {
    tools: Tools,
    mount_points: Vec<MountPoint>,
    replication: Replication,
}

impl From<FileSystemParts> for FileSystem {
    fn from(parts: FileSystemParts) -> Self {
        let FileSystemParts {
            tools,
            mount_points,
            replication,
        } = parts;
        Self {
            tools,
            mount_points,
            replication,
        }
    }
}

impl FileSystem {
    #[must_use]
    pub fn tools(&self) -> &Tools {
        &self.tools
    }

    #[must_use]
    pub fn mount_points(&self) -> &[MountPoint] {
        &self.mount_points
    }

    #[must_use]
    pub fn replication(&self) -> Replication {
        self.replication
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_file_system_retains_its_mount_points_and_its_replication() {
        let parts = FileSystemParts {
            tools: crate::storage::declaration::tools::Tools::from(
                crate::storage::declaration::tools::parts::ToolsParts {
                    probe: None,
                    creation: None,
                    growth: None,
                    migration: None,
                    shrinkage: None,
                    mount: None,
                    opening: None,
                    closing: None,
                },
            ),
            mount_points: vec![MountPoint::from("/efi")],
            replication: Replication::Every,
        };

        let file_system = FileSystem::from(parts);

        assert_eq!(file_system.mount_points(), &[MountPoint::from("/efi")]);
        assert_eq!(file_system.replication(), Replication::Every);
    }
}
