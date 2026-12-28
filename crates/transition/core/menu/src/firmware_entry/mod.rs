pub mod parts;

use core::fmt;

use crate::boot_entry::BootEntry;
use crate::boot_index::BootIndex;
use parts::FirmwareEntryParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct FirmwareEntry {
    boot_index: BootIndex,
    boot_entry: BootEntry,
}

impl From<FirmwareEntryParts> for FirmwareEntry {
    fn from(parts: FirmwareEntryParts) -> Self {
        let FirmwareEntryParts {
            boot_index,
            boot_entry,
        } = parts;
        Self {
            boot_index,
            boot_entry,
        }
    }
}

impl fmt::Display for FirmwareEntry {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        let parameters = self.boot_entry.parameters().join(" ");
        write!(
            formatter,
            "{} {} {} {} {} {parameters}",
            self.boot_index,
            self.boot_entry.flavor(),
            self.boot_entry.ordinal(),
            self.boot_entry.kernel(),
            self.boot_entry.initramfs(),
        )
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::boot_entry::parts::BootEntryParts;
    use crate::boot_index::parts::BootIndexParts;
    use alloc::borrow::ToOwned;
    use alloc::string::ToString;
    use alloc::vec;

    #[test]
    fn a_firmware_entry_names_its_boot_number_its_flavor_its_ordinal_and_its_start() {
        let boot_index_parts = BootIndexParts {
            flavor_byte: 0xC3,
            ordinal: 5,
        };
        let boot_entry_parts = BootEntryParts {
            title: "cymenixos 5 eac".to_owned(),
            flavor: "eac".to_owned(),
            ordinal: 5,
            kernel: "/boot/files/a-bzImage".to_owned(),
            initramfs: "/boot/files/b-initrd".to_owned(),
            parameters: vec!["quiet".to_owned(), "init=/nix/store/c/init".to_owned()],
        };
        let parts = FirmwareEntryParts {
            boot_index: BootIndex::from(boot_index_parts),
            boot_entry: BootEntry::from(boot_entry_parts),
        };

        let firmware_entry = FirmwareEntry::from(parts);

        assert_eq!(
            firmware_entry.to_string(),
            "C305 eac 5 /boot/files/a-bzImage /boot/files/b-initrd quiet init=/nix/store/c/init"
        );
    }
}
