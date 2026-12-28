use alloc::string::String;
use alloc::vec::Vec;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct BootEntryParts {
    pub title: String,
    pub flavor: String,
    pub ordinal: usize,
    pub kernel: String,
    pub initramfs: String,
    pub parameters: Vec<String>,
}
