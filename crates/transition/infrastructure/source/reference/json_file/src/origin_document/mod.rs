use serde::Deserialize;
use transition_application::reference::value_origin::ValueOrigin;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Deserialize)]
#[serde(rename_all = "lowercase")]
pub enum OriginDocument {
    Default,
    Configuration,
}

impl From<OriginDocument> for ValueOrigin {
    fn from(document: OriginDocument) -> Self {
        match document {
            OriginDocument::Default => Self::Default,
            OriginDocument::Configuration => Self::Configuration,
        }
    }
}
