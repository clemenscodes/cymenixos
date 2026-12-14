use super::named_secret::NamedSecret;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SplittingRequest {
    pub secrets: Vec<NamedSecret>,
    pub directory: String,
    pub recipients: Vec<String>,
}
