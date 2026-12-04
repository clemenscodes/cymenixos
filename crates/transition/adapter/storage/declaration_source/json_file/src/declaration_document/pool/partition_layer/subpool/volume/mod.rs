use serde::Deserialize;
use transition_core_storage_declaration::device_path::DevicePath;
use transition_core_storage_declaration::file_system::FileSystem;
use transition_core_storage_declaration::layer_name::LayerName;
use transition_core_storage_declaration::tools::Tools;
use transition_core_storage_declaration::volume::Volume;
use transition_core_storage_declaration::volume::parts::VolumeParts;

use crate::declaration_document::file_system::FileSystemDocument;
use crate::declaration_document::tools::ToolsDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct VolumeDocument {
    name: String,
    device: String,
    #[serde(default)]
    tools: ToolsDocument,
    file_system: Option<FileSystemDocument>,
}

impl From<VolumeDocument> for Volume {
    fn from(document: VolumeDocument) -> Self {
        let VolumeDocument {
            name,
            device,
            tools,
            file_system,
        } = document;
        let parts = VolumeParts {
            name: LayerName::from(name),
            device: DevicePath::from(device),
            tools: Tools::from(tools),
            file_system: file_system.map(FileSystem::from),
        };
        Self::from(parts)
    }
}
