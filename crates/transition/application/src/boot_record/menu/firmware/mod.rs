pub mod parts;

use std::collections::BTreeMap;

use transition_core_menu::firmware::Firmware as MenuFirmware;
use transition_core_menu::firmware::parts::FirmwareParts as MenuFirmwareParts;

use parts::FirmwareParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Firmware {
    entry_template: String,
    flavors: BTreeMap<String, u8>,
    list_path: String,
}

impl From<FirmwareParts> for Firmware {
    fn from(parts: FirmwareParts) -> Self {
        let FirmwareParts {
            entry_template,
            flavors,
            list_path,
        } = parts;
        Self {
            entry_template,
            flavors,
            list_path,
        }
    }
}

impl From<&Firmware> for MenuFirmware {
    fn from(firmware: &Firmware) -> Self {
        let entry_template = firmware.entry_template.clone();
        let flavors = firmware.flavors.clone();
        let parts = MenuFirmwareParts {
            entry_template,
            flavors,
        };
        Self::from(parts)
    }
}

impl Firmware {
    #[must_use]
    pub fn entry_template(&self) -> &str {
        &self.entry_template
    }

    #[must_use]
    pub fn list_path(&self) -> &str {
        &self.list_path
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_firmware_keeps_its_entry_template_its_flavors_and_the_path_of_its_list() {
        let mut flavors = BTreeMap::new();
        flavors.insert("eac".to_owned(), 0xC3);
        let parts = FirmwareParts {
            entry_template: "bootnext @boot_number@\n".to_owned(),
            flavors,
            list_path: "/boot/grub/firmware_generations".to_owned(),
        };

        let firmware = Firmware::from(parts);

        assert_eq!(firmware.entry_template(), "bootnext @boot_number@\n");
        assert_eq!(
            MenuFirmware::from(&firmware).maybe_flavor_byte("eac"),
            Some(0xC3)
        );
        assert_eq!(firmware.list_path(), "/boot/grub/firmware_generations");
    }
}
