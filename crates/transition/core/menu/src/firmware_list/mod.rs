use alloc::vec::Vec;
use core::fmt;

use crate::firmware_entry::FirmwareEntry;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct FirmwareList {
    entries: Vec<FirmwareEntry>,
}

impl From<Vec<FirmwareEntry>> for FirmwareList {
    fn from(entries: Vec<FirmwareEntry>) -> Self {
        Self { entries }
    }
}

impl fmt::Display for FirmwareList {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        for entry in &self.entries {
            writeln!(formatter, "{entry}")?;
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::string::ToString;

    #[test]
    fn an_empty_firmware_list_is_no_text() {
        let entries = Vec::new();

        let firmware_list = FirmwareList::from(entries);

        assert_eq!(firmware_list.to_string(), "");
    }
}
