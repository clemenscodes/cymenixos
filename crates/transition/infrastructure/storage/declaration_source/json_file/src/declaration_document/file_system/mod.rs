mod replication;

use serde::Deserialize;
use transition_application::storage::declaration::file_system::FileSystem;
use transition_application::storage::declaration::file_system::parts::FileSystemParts;
use transition_application::storage::declaration::mount_point::MountPoint;
use transition_application::storage::declaration::replication::Replication;
use transition_application::storage::declaration::tools::Tools;

use crate::declaration_document::tools::ToolsDocument;
use replication::ReplicationDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct FileSystemDocument {
    tools: ToolsDocument,
    mount_points: Vec<String>,
    replication: ReplicationDocument,
}

impl From<FileSystemDocument> for FileSystem {
    fn from(document: FileSystemDocument) -> Self {
        let FileSystemDocument {
            tools,
            mount_points: mount_point_texts,
            replication,
        } = document;
        let mount_points = mount_point_texts
            .into_iter()
            .map(MountPoint::from)
            .collect();
        let parts = FileSystemParts {
            tools: Tools::from(tools),
            mount_points,
            replication: Replication::from(replication),
        };
        Self::from(parts)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_file_system_retains_its_mount_points_in_order() -> Result<(), serde_json::Error> {
        let text = r#"{"tools": {}, "mount_points": ["/", "/home"], "replication": "first"}"#;
        let document: FileSystemDocument = serde_json::from_str(text)?;

        let file_system = FileSystem::from(document);

        let mount_points: Vec<&str> = file_system
            .mount_points()
            .iter()
            .map(MountPoint::text)
            .collect();
        assert_eq!(mount_points, vec!["/", "/home"]);
        assert_eq!(file_system.replication(), Replication::First);
        Ok(())
    }

    #[test]
    fn an_unknown_replication_is_an_error() {
        let text = r#"{"tools": {}, "mount_points": [], "replication": "mirror"}"#;

        let document: Result<FileSystemDocument, serde_json::Error> = serde_json::from_str(text);

        assert!(document.is_err());
    }
}
