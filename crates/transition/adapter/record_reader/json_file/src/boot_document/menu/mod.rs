use serde::Deserialize;
use transition_application::boot_record::menu::Menu;
use transition_application::boot_record::menu::parts::MenuParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct MenuDocument {
    path: String,
    header: String,
    entry_template: String,
}

impl From<MenuDocument> for Menu {
    fn from(document: MenuDocument) -> Self {
        let MenuDocument {
            path,
            header,
            entry_template,
        } = document;
        let parts = MenuParts {
            path,
            header,
            entry_template,
        };
        Self::from(parts)
    }
}
