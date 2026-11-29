use core::fmt;

use crate::boot_entry::BootEntry;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Menu {
    header: String,
    entry_template: String,
    entries: Vec<BootEntry>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct MenuParts {
    pub header: String,
    pub entry_template: String,
    pub entries: Vec<BootEntry>,
}

impl From<MenuParts> for Menu {
    fn from(parts: MenuParts) -> Self {
        let MenuParts {
            header,
            entry_template,
            entries,
        } = parts;
        Self {
            header,
            entry_template,
            entries,
        }
    }
}

impl fmt::Display for Menu {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter.write_str(&self.header)?;
        for entry in &self.entries {
            let parameters = entry.parameters().join(" ");
            let title = entry.title();
            let kernel = entry.kernel();
            let initramfs = entry.initramfs();
            let text = self
                .entry_template
                .replace("@title@", title)
                .replace("@kernel@", kernel)
                .replace("@initramfs@", initramfs)
                .replace("@parameters@", &parameters);
            formatter.write_str(&text)?;
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::boot_entry::BootEntryParts;

    #[test]
    fn a_menu_fills_the_template_for_every_entry_after_its_header() {
        let entry_parts = BootEntryParts {
            title: "cymenixos 2".to_owned(),
            kernel: "/boot/a/kernel".to_owned(),
            initramfs: "/boot/a/initramfs".to_owned(),
            parameters: vec![
                "console=ttyS0".to_owned(),
                "init=/nix/store/g/activation".to_owned(),
            ],
        };
        let entry = BootEntry::from(entry_parts);
        let parts = MenuParts {
            header: "set timeout=1\n".to_owned(),
            entry_template: "entry @title@ @kernel@ @initramfs@ @parameters@\n".to_owned(),
            entries: vec![entry],
        };

        let menu = Menu::from(parts);

        let text = menu.to_string();
        let expectation = "set timeout=1\nentry cymenixos 2 /boot/a/kernel /boot/a/initramfs console=ttyS0 init=/nix/store/g/activation\n";
        assert_eq!(text, expectation);
    }
}
