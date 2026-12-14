#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct FlavorRecordParts {
    pub default_flavor: String,
    pub flavors: Vec<String>,
}
