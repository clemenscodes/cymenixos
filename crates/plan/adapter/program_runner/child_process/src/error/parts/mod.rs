#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ErrorParts {
    pub program: String,
    pub description: String,
}
