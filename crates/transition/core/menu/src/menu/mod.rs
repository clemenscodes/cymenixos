pub mod parts;

use alloc::format;
use alloc::string::String;
use alloc::string::ToString;
use alloc::vec;
use alloc::vec::Vec;
use core::fmt;

use crate::boot_entry::BootEntry;
use crate::boot_index::BootIndex;
use crate::boot_index::parts::BootIndexParts;
use crate::firmware::Firmware;
use crate::firmware_entry::FirmwareEntry;
use crate::firmware_entry::parts::FirmwareEntryParts;
use crate::firmware_list::FirmwareList;
use parts::MenuParts;

pub const DEFAULT_IDENTIFIER: &str = "default";
pub const FLAVOR_GROUP_IDENTIFIER: &str = "flavors";
const FLAVOR_GROUP_TITLE: &str = "Flavors";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Menu {
    header: String,
    entry_template: String,
    firmware: Option<Firmware>,
    group_template: Option<String>,
    selection_template: Option<String>,
    default_flavor: String,
    entries: Vec<BootEntry>,
}

impl From<MenuParts> for Menu {
    fn from(parts: MenuParts) -> Self {
        let MenuParts {
            header,
            entry_template,
            firmware,
            group_template,
            selection_template,
            default_flavor,
            entries,
        } = parts;
        Self {
            header,
            entry_template,
            firmware,
            group_template,
            selection_template,
            default_flavor,
            entries,
        }
    }
}

#[must_use]
pub fn entry_path(flavor: &str, ordinal: usize) -> String {
    format!("{FLAVOR_GROUP_IDENTIFIER}>{flavor}>{flavor}-{ordinal}")
}

fn template_text(
    template: &str,
    entry: &BootEntry,
    identifier: &str,
    boot_index_text: &str,
) -> String {
    let title = entry.title();
    let kernel = entry.kernel();
    let initramfs = entry.initramfs();
    let parameters = entry.parameters().join(" ");
    template
        .replace("@title@", title)
        .replace("@identifier@", identifier)
        .replace("@boot_index@", boot_index_text)
        .replace("@kernel@", kernel)
        .replace("@initramfs@", initramfs)
        .replace("@parameters@", &parameters)
}

fn group_text(template: &str, title: &str, identifier: &str, entries: &str) -> String {
    template
        .replace("@title@", title)
        .replace("@identifier@", identifier)
        .replace("@entries@", entries)
}

impl Menu {
    #[must_use]
    pub fn firmware_list(&self) -> FirmwareList {
        let mut firmware_entries = Vec::new();
        for flavor in self.flavor_order() {
            for entry in self.flavor_entries(flavor) {
                let Some(boot_index) = self.maybe_boot_index(entry) else {
                    continue;
                };
                let boot_entry = entry.clone();
                let parts = FirmwareEntryParts {
                    boot_index,
                    boot_entry,
                };
                firmware_entries.push(FirmwareEntry::from(parts));
            }
        }
        FirmwareList::from(firmware_entries)
    }

    fn maybe_boot_index(&self, entry: &BootEntry) -> Option<BootIndex> {
        let flavor = entry.flavor();
        let flavor_byte = self.firmware.as_ref()?.maybe_flavor_byte(flavor)?;
        let ordinal = entry.ordinal();
        let parts = BootIndexParts {
            flavor_byte,
            ordinal,
        };
        Some(BootIndex::from(parts))
    }

    fn entry_text(&self, entry: &BootEntry, identifier: &str) -> String {
        if let Some(firmware) = &self.firmware
            && let Some(boot_index) = self.maybe_boot_index(entry)
        {
            let template = firmware.entry_template();
            let boot_index_text = boot_index.to_string();
            return template_text(template, entry, identifier, &boot_index_text);
        }
        let template = self.entry_template.as_str();
        let boot_index_text = String::new();
        template_text(template, entry, identifier, &boot_index_text)
    }

    fn flavor_order(&self) -> Vec<&str> {
        let mut flavors = vec![self.default_flavor.as_str()];
        for entry in &self.entries {
            if !flavors.contains(&entry.flavor()) {
                flavors.push(entry.flavor());
            }
        }
        flavors
    }

    fn flavor_entries(&self, flavor: &str) -> Vec<&BootEntry> {
        let mut entries: Vec<&BootEntry> = self
            .entries
            .iter()
            .filter(|entry| entry.flavor() == flavor)
            .collect();
        entries.sort_by_key(|entry| core::cmp::Reverse(entry.ordinal()));
        entries
    }

    fn nested_text(&self, group_template: &str, selection_template: &str) -> String {
        let default_entries = self.flavor_entries(&self.default_flavor);
        let mut text = selection_template.replace("@default@", DEFAULT_IDENTIFIER);
        if let Some(default_entry) = default_entries.first() {
            text.push_str(&self.entry_text(default_entry, DEFAULT_IDENTIFIER));
        }
        for flavor in self.flavor_order() {
            if flavor == self.default_flavor {
                continue;
            }
            if let Some(newest_entry) = self.flavor_entries(flavor).first() {
                text.push_str(&self.entry_text(newest_entry, flavor));
            }
        }
        let mut flavor_groups = String::new();
        for flavor in self.flavor_order() {
            let entries: String = self
                .flavor_entries(flavor)
                .into_iter()
                .map(|entry| self.entry_text(entry, &entry.identifier()))
                .collect();
            if entries.is_empty() {
                continue;
            }
            flavor_groups.push_str(&group_text(group_template, flavor, flavor, &entries));
        }
        text.push_str(&group_text(
            group_template,
            FLAVOR_GROUP_TITLE,
            FLAVOR_GROUP_IDENTIFIER,
            &flavor_groups,
        ));
        text
    }
}

impl fmt::Display for Menu {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(&self.header)?;
        if let (Some(group_template), Some(selection_template)) =
            (&self.group_template, &self.selection_template)
        {
            return formatter.write_str(&self.nested_text(group_template, selection_template));
        }
        for entry in &self.entries {
            formatter.write_str(&self.entry_text(entry, &entry.identifier()))?;
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::borrow::ToOwned;
    use alloc::collections::BTreeMap;

    use crate::boot_entry::parts::BootEntryParts;
    use crate::firmware::parts::FirmwareParts;

    fn entry_factory(flavor: &str, ordinal: usize) -> BootEntry {
        let parts = BootEntryParts {
            title: format!("cymenixos {ordinal} {flavor}"),
            flavor: flavor.to_owned(),
            ordinal,
            kernel: format!("/boot/{flavor}-{ordinal}/kernel"),
            initramfs: format!("/boot/{flavor}-{ordinal}/initramfs"),
            parameters: vec!["console=ttyS0".to_owned()],
        };
        BootEntry::from(parts)
    }

    fn menu_factory(group_template: Option<&str>, entries: Vec<BootEntry>) -> Menu {
        firmware_menu_factory(group_template, BTreeMap::new(), entries)
    }

    fn firmware_factory(flavors: BTreeMap<String, u8>) -> Option<Firmware> {
        if flavors.is_empty() {
            return None;
        }
        let parts = FirmwareParts {
            entry_template: "firmware @identifier@ @title@ @boot_index@\n".to_owned(),
            flavors,
        };
        Some(Firmware::from(parts))
    }

    fn firmware_menu_factory(
        group_template: Option<&str>,
        flavors: BTreeMap<String, u8>,
        entries: Vec<BootEntry>,
    ) -> Menu {
        let parts = MenuParts {
            header: "set timeout=1\n".to_owned(),
            entry_template: "entry @identifier@ @title@ @kernel@ @parameters@\n".to_owned(),
            firmware: firmware_factory(flavors),
            group_template: group_template.map(str::to_owned),
            selection_template: group_template.map(|_| "select @default@\n".to_owned()),
            default_flavor: "desktop".to_owned(),
            entries,
        };
        Menu::from(parts)
    }

    #[test]
    fn a_menu_without_a_group_template_lists_every_entry_after_its_header() {
        let menu = menu_factory(None, vec![entry_factory("desktop", 2)]);

        let text = menu.to_string();

        let expectation = "set timeout=1\n\
                           entry desktop-2 cymenixos 2 desktop /boot/desktop-2/kernel console=ttyS0\n";
        assert_eq!(text, expectation);
    }

    #[test]
    fn a_menu_offers_the_newest_generation_of_every_flavor_at_its_top_and_groups_every_flavor() {
        let entries = vec![
            entry_factory("desktop", 2),
            entry_factory("eac", 2),
            entry_factory("desktop", 1),
            entry_factory("eac", 1),
        ];
        let menu = menu_factory(Some("group @identifier@ @title@ {\n@entries@}\n"), entries);

        let text = menu.to_string();

        let expectation = "set timeout=1\n\
                           select default\n\
                           entry default cymenixos 2 desktop /boot/desktop-2/kernel console=ttyS0\n\
                           entry eac cymenixos 2 eac /boot/eac-2/kernel console=ttyS0\n\
                           group flavors Flavors {\n\
                           group desktop desktop {\n\
                           entry desktop-2 cymenixos 2 desktop /boot/desktop-2/kernel console=ttyS0\n\
                           entry desktop-1 cymenixos 1 desktop /boot/desktop-1/kernel console=ttyS0\n\
                           }\n\
                           group eac eac {\n\
                           entry eac-2 cymenixos 2 eac /boot/eac-2/kernel console=ttyS0\n\
                           entry eac-1 cymenixos 1 eac /boot/eac-1/kernel console=ttyS0\n\
                           }\n\
                           }\n";
        assert_eq!(text, expectation);
    }

    #[test]
    fn an_entry_of_a_firmware_flavor_starts_its_boot_number_inside_the_nested_menu() {
        let mut flavors = BTreeMap::new();
        flavors.insert("eac".to_owned(), 0xC3);
        let entries = vec![
            entry_factory("desktop", 2),
            entry_factory("eac", 2),
            entry_factory("eac", 1),
        ];
        let group_template = Some("group @identifier@ @title@ {\n@entries@}\n");
        let menu = firmware_menu_factory(group_template, flavors, entries);

        let text = menu.to_string();

        let expectation = "set timeout=1\n\
                           select default\n\
                           entry default cymenixos 2 desktop /boot/desktop-2/kernel console=ttyS0\n\
                           firmware eac cymenixos 2 eac C302\n\
                           group flavors Flavors {\n\
                           group desktop desktop {\n\
                           entry desktop-2 cymenixos 2 desktop /boot/desktop-2/kernel console=ttyS0\n\
                           }\n\
                           group eac eac {\n\
                           firmware eac-2 cymenixos 2 eac C302\n\
                           firmware eac-1 cymenixos 1 eac C301\n\
                           }\n\
                           }\n";
        assert_eq!(text, expectation);
    }

    #[test]
    fn the_default_entry_of_a_firmware_flavor_starts_its_boot_number() {
        let mut flavors = BTreeMap::new();
        flavors.insert("desktop".to_owned(), 0x0A);
        let entries = vec![entry_factory("desktop", 3)];
        let group_template = Some("group @identifier@ @title@ {\n@entries@}\n");
        let menu = firmware_menu_factory(group_template, flavors, entries);

        let text = menu.to_string();

        let expectation = "set timeout=1\n\
                           select default\n\
                           firmware default cymenixos 3 desktop 0A03\n\
                           group flavors Flavors {\n\
                           group desktop desktop {\n\
                           firmware desktop-3 cymenixos 3 desktop 0A03\n\
                           }\n\
                           }\n";
        assert_eq!(text, expectation);
    }

    #[test]
    fn an_entry_of_a_firmware_flavor_names_its_start_through_the_bootloader_as_well() {
        let mut flavors = BTreeMap::new();
        flavors.insert("eac".to_owned(), 0xC3);
        let parts = FirmwareParts {
            entry_template: "bootnext @boot_index@ or @kernel@ @initramfs@ @parameters@\n"
                .to_owned(),
            flavors,
        };
        let firmware = Some(Firmware::from(parts));
        let menu_parts = MenuParts {
            header: String::new(),
            entry_template: String::new(),
            firmware,
            group_template: None,
            selection_template: None,
            default_flavor: "eac".to_owned(),
            entries: vec![entry_factory("eac", 5)],
        };
        let menu = Menu::from(menu_parts);

        let text = menu.to_string();

        assert_eq!(
            text,
            "bootnext C305 or /boot/eac-5/kernel /boot/eac-5/initramfs console=ttyS0\n"
        );
    }

    #[test]
    fn the_firmware_list_names_every_entry_of_a_firmware_flavor_newest_first() {
        let mut flavors = BTreeMap::new();
        flavors.insert("eac".to_owned(), 0xC3);
        flavors.insert("rescue".to_owned(), 0xC4);
        let entries = vec![
            entry_factory("desktop", 2),
            entry_factory("eac", 1),
            entry_factory("rescue", 1),
            entry_factory("eac", 2),
        ];
        let menu = firmware_menu_factory(None, flavors, entries);

        let firmware_list = menu.firmware_list();

        let expectation = "C302 eac 2 /boot/eac-2/kernel /boot/eac-2/initramfs console=ttyS0\n\
                           C301 eac 1 /boot/eac-1/kernel /boot/eac-1/initramfs console=ttyS0\n\
                           C401 rescue 1 /boot/rescue-1/kernel /boot/rescue-1/initramfs console=ttyS0\n";
        assert_eq!(firmware_list.to_string(), expectation);
    }

    #[test]
    fn a_menu_without_a_firmware_flavor_has_an_empty_firmware_list() {
        let entries = vec![entry_factory("desktop", 2)];
        let menu = menu_factory(None, entries);

        let firmware_list = menu.firmware_list();

        assert_eq!(firmware_list.to_string(), "");
    }

    #[test]
    fn the_path_of_an_entry_names_the_group_of_the_flavors_and_the_flavor() {
        let path = entry_path("eac", 16);

        assert_eq!(path, "flavors>eac>eac-16");
    }
}
