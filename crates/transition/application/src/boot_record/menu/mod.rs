pub mod parts;

use parts::MenuParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Menu {
    path: String,
    header: String,
    entry_template: String,
}

impl From<MenuParts> for Menu {
    fn from(parts: MenuParts) -> Self {
        let MenuParts {
            path,
            header,
            entry_template,
        } = parts;
        Self {
            path,
            header,
            entry_template,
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
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_menu_keeps_its_path_its_header_and_its_entry_template() {
        let parts = MenuParts {
            path: "/boot/grub/grub.cfg".to_owned(),
            header: "set timeout=1\n".to_owned(),
            entry_template: "entry @title@\n".to_owned(),
        };

        let menu = Menu::from(parts);

        assert_eq!(menu.path(), "/boot/grub/grub.cfg");
        assert_eq!(menu.header(), "set timeout=1\n");
        assert_eq!(menu.entry_template(), "entry @title@\n");
    }
}
