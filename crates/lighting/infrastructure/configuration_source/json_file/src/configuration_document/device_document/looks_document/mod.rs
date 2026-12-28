use serde::Deserialize;

use crate::configuration_document::device_document::look_document::LookDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct LooksDocument {
    illumination: LookDocument,
    darkness: Option<LookDocument>,
}

impl LooksDocument {
    #[must_use]
    pub fn illumination(&self) -> &LookDocument {
        &self.illumination
    }

    #[must_use]
    pub fn maybe_darkness(&self) -> Option<&LookDocument> {
        self.darkness.as_ref()
    }
}
