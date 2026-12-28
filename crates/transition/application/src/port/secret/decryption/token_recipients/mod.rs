#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct TokenRecipients {
    pub serial: String,
    pub recipients: Vec<String>,
}
