use crate::boot_record::files::Files;
use crate::boot_record::menu::Menu;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct BootRecordParts {
    pub kernel: String,
    pub initramfs: String,
    pub parameters: Vec<String>,
    pub menu: Menu,
    pub files: Files,
    pub firmware_selection: Option<String>,
}
