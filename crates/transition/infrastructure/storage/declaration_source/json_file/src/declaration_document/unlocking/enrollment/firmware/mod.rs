use serde::Deserialize;
use transition_application::firmware_image::FirmwareImage;
use transition_application::storage::declaration::tool::Tool;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct FirmwareDocument {
    source: String,
    measurement: String,
}

impl From<FirmwareDocument> for FirmwareImage {
    fn from(document: FirmwareDocument) -> Self {
        let FirmwareDocument {
            source,
            measurement,
        } = document;
        Self {
            path: source,
            measurement: Tool::from(measurement),
        }
    }
}
