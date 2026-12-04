use serde::Deserialize;
use transition_core_storage_declaration::device_path::DevicePath;
use transition_core_storage_declaration::file_system::FileSystem;
use transition_core_storage_declaration::layer_name::LayerName;
use transition_core_storage_declaration::volume::Volume;
use transition_core_storage_declaration::volume::parts::VolumeParts;

use crate::declaration_document::file_system::FileSystemDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct VolumeDocument {
    name: String,
    device: String,
    file_system: Option<FileSystemDocument>,
}

impl From<VolumeDocument> for Volume {
    fn from(document: VolumeDocument) -> Self {
        let VolumeDocument {
            name,
            device,
            file_system,
        } = document;
        let parts = VolumeParts {
            name: LayerName::from(name),
            device: DevicePath::from(device),
            file_system: file_system.map(FileSystem::from),
        };
        Self::from(parts)
    }
}
