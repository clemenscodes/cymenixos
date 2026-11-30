#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct EnvironmentVariableParts {
    pub name: String,
    pub value: String,
}
