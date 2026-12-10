use crate::boot_entry::BootEntry;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct MenuParts {
    pub header: String,
    pub entry_template: String,
    pub group_template: Option<String>,
    pub selection_template: Option<String>,
    pub default_flavor: String,
    pub entries: Vec<BootEntry>,
}
