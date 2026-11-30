#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct MenuParts {
    pub path: String,
    pub header: String,
    pub entry_template: String,
}
