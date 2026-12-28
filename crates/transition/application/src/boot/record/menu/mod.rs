pub mod environment;
pub mod firmware;
pub mod parts;

use environment::Environment;
use firmware::Firmware;
use parts::MenuParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Menu {
    path: String,
    header: String,
    entry_template: String,
    firmware: Option<Firmware>,
    group_template: Option<String>,
    selection_template: Option<String>,
    environment: Option<Environment>,
}

impl From<MenuParts> for Menu {
    fn from(parts: MenuParts) -> Self {
        let MenuParts {
            path,
            header,
            entry_template,
            firmware,
            group_template,
            selection_template,
            environment,
        } = parts;
        Self {
            path,
            header,
            entry_template,
            firmware,
            group_template,
            selection_template,
            environment,
        }
    }
}

impl Menu {
    #[must_use]
    pub fn path(&self) -> &str {
        &self.path
    }

    #[must_use]
    pub fn header(&self) -> &str {
        &self.header
    }

    #[must_use]
    pub fn entry_template(&self) -> &str {
        &self.entry_template
    }

    #[must_use]
    pub const fn maybe_firmware(&self) -> Option<&Firmware> {
        self.firmware.as_ref()
    }

    #[must_use]
    pub fn group_template(&self) -> Option<&str> {
        self.group_template.as_deref()
    }

    #[must_use]
    pub fn selection_template(&self) -> Option<&str> {
        self.selection_template.as_deref()
    }

    #[must_use]
    pub const fn environment(&self) -> Option<&Environment> {
        self.environment.as_ref()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_menu_retains_its_path_its_header_and_its_entry_template() {
        let parts = MenuParts {
            path: "/boot/grub/grub.cfg".to_owned(),
            header: "set timeout=1\n".to_owned(),
            entry_template: "entry @title@\n".to_owned(),
            firmware: None,
            group_template: None,
            selection_template: None,
            environment: None,
        };

        let menu = Menu::from(parts);

        assert_eq!(menu.path(), "/boot/grub/grub.cfg");
        assert_eq!(menu.header(), "set timeout=1\n");
        assert_eq!(menu.entry_template(), "entry @title@\n");
        assert_eq!(menu.group_template(), None);
    }
}
