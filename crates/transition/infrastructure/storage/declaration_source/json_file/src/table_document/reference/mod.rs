use serde::Deserialize;
use transition_application::storage::table::reference::Reference;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum ReferenceDocument {
    #[default]
    Identifier,
    Label,
}

impl From<ReferenceDocument> for Reference {
    fn from(document: ReferenceDocument) -> Self {
        match document {
            ReferenceDocument::Identifier => Self::Identifier,
            ReferenceDocument::Label => Self::Label,
        }
    }
}
