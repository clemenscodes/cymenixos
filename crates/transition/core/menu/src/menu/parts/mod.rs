use alloc::string::String;
use alloc::vec::Vec;

use crate::boot_entry::BootEntry;
use crate::firmware::Firmware;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct MenuParts {
    pub header: String,
    pub entry_template: String,
    pub firmware: Option<Firmware>,
    pub group_template: Option<String>,
    pub selection_template: Option<String>,
    pub default_flavor: String,
    pub entries: Vec<BootEntry>,
}
