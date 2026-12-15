#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DecryptionRequest {
    pub purpose: Option<String>,
    pub encrypted_files: Vec<String>,
}
