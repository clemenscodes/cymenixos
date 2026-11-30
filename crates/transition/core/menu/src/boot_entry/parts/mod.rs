#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct BootEntryParts {
    pub title: String,
    pub kernel: String,
    pub initramfs: String,
    pub parameters: Vec<String>,
}
