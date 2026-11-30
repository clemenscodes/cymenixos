#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DatabaseGroupParts {
    pub name: String,
    pub identifier: u32,
    pub member_names: Vec<String>,
}
