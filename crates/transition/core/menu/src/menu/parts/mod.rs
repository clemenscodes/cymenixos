use crate::boot_entry::BootEntry;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct MenuParts {
    pub header: String,
    pub entry_template: String,
    pub entries: Vec<BootEntry>,
}
