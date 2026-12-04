use serde::Deserialize;
use transition_core_storage_partition::kind::Kind;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum KindDocument {
    Data,
    BiosBoot,
    EfiSystem,
}

impl From<KindDocument> for Kind {
    fn from(document: KindDocument) -> Self {
        match document {
            KindDocument::Data => Self::Data,
            KindDocument::BiosBoot => Self::BiosBoot,
            KindDocument::EfiSystem => Self::EfiSystem,
        }
    }
}
