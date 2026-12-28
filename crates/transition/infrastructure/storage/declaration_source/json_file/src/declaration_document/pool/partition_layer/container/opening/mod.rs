use serde::Deserialize;
use transition_application::storage::declaration::device_path::DevicePath;
use transition_application::storage::declaration::mapper_name::MapperName;
use transition_application::storage::declaration::opening::Opening;
use transition_application::storage::declaration::opening::parts::OpeningParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct OpeningDocument {
    mapper_name: String,
    device: String,
}

impl From<OpeningDocument> for Opening {
    fn from(document: OpeningDocument) -> Self {
        let OpeningDocument {
            mapper_name,
            device,
        } = document;
        let parts = OpeningParts {
            mapper_name: MapperName::from(mapper_name),
            device: DevicePath::from(device),
        };
        Self::from(parts)
    }
}
