use super::kind_file::KindFile;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DivisionRequest {
    pub document: String,
    pub directory: String,
    pub kind_files: Vec<KindFile>,
    pub recipients: Vec<String>,
}
