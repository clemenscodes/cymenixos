#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct FilesParts {
    pub directory: String,
    pub mount_point: String,
}
