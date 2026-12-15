#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ResealingRequest {
    pub encrypted_files: Vec<String>,
    pub recipients: Vec<String>,
}
