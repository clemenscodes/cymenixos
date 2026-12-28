#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ErrorParts {
    pub path: String,
    pub description: String,
}
