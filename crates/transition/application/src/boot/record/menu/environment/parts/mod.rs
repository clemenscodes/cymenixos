#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct EnvironmentParts {
    pub path: String,
    pub template: String,
    pub size: usize,
    pub filler: String,
}
