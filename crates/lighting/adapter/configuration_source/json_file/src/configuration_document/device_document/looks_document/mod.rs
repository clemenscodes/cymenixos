use serde::Deserialize;

use crate::configuration_document::device_document::look_document::LookDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct LooksDocument {
    pub illumination: LookDocument,
    pub darkness: Option<LookDocument>,
}
