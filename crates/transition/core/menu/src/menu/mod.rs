pub mod parts;

use core::fmt;

use crate::boot_entry::BootEntry;
use parts::MenuParts;

pub const DEFAULT_IDENTIFIER: &str = "default";
pub const FLAVOR_GROUP_IDENTIFIER: &str = "flavors";
const FLAVOR_GROUP_TITLE: &str = "Flavors";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Menu {
    header: String,
    entry_template: String,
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
            group_template,
            selection_template,
            default_flavor,
            entries,
        } = parts;
        Self {
            header,
            entry_template,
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

fn group_text(template: &str, title: &str, identifier: &str, entries: &str) -> String {
    template
        .replace("@title@", title)
        .replace("@identifier@", identifier)
        .replace("@entries@", entries)
}

impl Menu {
    fn entry_text(&self, entry: &BootEntry, identifier: &str) -> String {
        let parameters = entry.parameters().join(" ");
        self.entry_template
            .replace("@title@", entry.title())
            .replace("@identifier@", identifier)
            .replace("@kernel@", entry.kernel())
            .replace("@initramfs@", entry.initramfs())
            .replace("@parameters@", &parameters)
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
    use crate::boot_entry::parts::BootEntryParts;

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
        let parts = MenuParts {
            header: "set timeout=1\n".to_owned(),
            entry_template: "entry @identifier@ @title@ @kernel@ @parameters@\n".to_owned(),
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
    fn a_menu_boots_the_newest_generation_of_the_default_flavor_and_groups_every_flavor() {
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
    fn the_path_of_an_entry_names_the_group_of_the_flavors_and_the_flavor() {
        let path = entry_path("eac", 16);

        assert_eq!(path, "flavors>eac>eac-16");
    }
}
