#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ExplanationRequest {
    pub generation: Option<String>,
    pub key: Option<String>,
    pub adapter: Option<String>,
}
