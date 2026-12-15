#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct RecipientCoverage {
    pub recipients: Vec<String>,
    pub losses: Vec<String>,
}
