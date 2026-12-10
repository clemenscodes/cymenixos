use crate::boot_entry::BootEntry;
use crate::boot_number::BootNumber;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct FirmwareEntryParts {
    pub boot_number: BootNumber,
    pub boot_entry: BootEntry,
}
