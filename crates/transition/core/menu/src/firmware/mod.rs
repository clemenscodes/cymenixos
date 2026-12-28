pub mod parts;

use alloc::collections::BTreeMap;
use alloc::string::String;

use parts::FirmwareParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct Firmware {
    entry_template: String,
    flavors: BTreeMap<String, u8>,
}

impl From<FirmwareParts> for Firmware {
    fn from(parts: FirmwareParts) -> Self {
        let FirmwareParts {
            entry_template,
            flavors,
        } = parts;
        Self {
            entry_template,
            flavors,
        }
    }
}

impl Firmware {
    #[must_use]
    pub fn entry_template(&self) -> &str {
        &self.entry_template
    }

    #[must_use]
    pub fn maybe_flavor_byte(&self, flavor: &str) -> Option<u8> {
        self.flavors.get(flavor).copied()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::borrow::ToOwned;

    #[test]
    fn a_firmware_names_the_byte_of_every_flavor_it_starts_and_of_no_other() {
        let mut flavors = BTreeMap::new();
        flavors.insert("eac".to_owned(), 0xC3);
        let parts = FirmwareParts {
            entry_template: "bootnext @boot_index@\n".to_owned(),
            flavors,
        };

        let firmware = Firmware::from(parts);

        assert_eq!(firmware.maybe_flavor_byte("eac"), Some(0xC3));
        assert_eq!(firmware.maybe_flavor_byte("desktop"), None);
    }
}
