#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ExtractionRequest {
    pub document: String,
    pub name: String,
    pub key_file: String,
}
