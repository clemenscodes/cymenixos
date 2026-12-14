use crate::boot_entry::BootEntry;
use crate::boot_index::BootIndex;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct FirmwareEntryParts {
    pub boot_index: BootIndex,
    pub boot_entry: BootEntry,
}
