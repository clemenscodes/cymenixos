pub mod parts;

use serde::Deserialize;

use crate::declaration_document::file_system::FileSystemDocument;
use crate::declaration_document::pool::partition_layer::container::ContainerDocument;
use crate::declaration_document::pool::partition_layer::container::opening::OpeningDocument;
use crate::declaration_document::pool::partition_layer::container::subpool::SubpoolDocument;
use crate::declaration_document::tools::ToolsDocument;
use parts::VolumeDocumentParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct VolumeDocument {
    name: String,
    device: String,
    #[serde(default)]
    tools: ToolsDocument,
    #[serde(default)]
    openings: Vec<OpeningDocument>,
    subpool: Option<SubpoolDocument>,
    file_system: Option<FileSystemDocument>,
    shrinkage: Option<String>,
}

impl From<VolumeDocument> for VolumeDocumentParts {
    fn from(document: VolumeDocument) -> Self {
        let VolumeDocument {
            name,
            device,
            tools,
            openings,
            subpool,
            file_system,
            shrinkage,
        } = document;
        let container = ContainerDocument {
            openings,
            subpool,
            file_system,
            shrinkage,
        };
        Self {
            name,
            device,
            tools,
            container,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn an_unknown_field_of_a_volume_is_an_error() {
        let text = r#"{"name": "root", "device": "vault/root", "openings": [], "subpool": null, "file_system": null, "shrinkage": null, "size": "10G"}"#;

        let document: Result<VolumeDocument, serde_json::Error> = serde_json::from_str(text);

        assert!(document.is_err());
    }

    #[test]
    fn a_volume_names_its_opening_on_its_raw_device() -> Result<(), serde_json::Error> {
        let text = r#"{"name": "vault", "device": "/dev/mapper/system-vault", "tools": {}, "openings": [{"mapper_name": "system-disk-vault", "device": "/dev/mapper/system-disk-vault"}], "subpool": null, "file_system": null, "shrinkage": null}"#;
        let document: VolumeDocument = serde_json::from_str(text)?;

        let parts = VolumeDocumentParts::from(document);

        assert_eq!(parts.device, "/dev/mapper/system-vault");
        assert_eq!(parts.container.openings.len(), 1);
        Ok(())
    }
}
