use crate::boot::record::files::Files;
use crate::boot::record::menu::Menu;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct BootRecordParts {
    pub kernel: String,
    pub initramfs: String,
    pub parameters: Vec<String>,
    pub menu: Menu,
    pub files: Files,
    pub firmware_selection: Option<String>,
    pub card_signature: bool,
}
