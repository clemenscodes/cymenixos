pub mod environment;

use environment::EnvironmentDocument;
use serde::Deserialize;
use transition_application::boot_record::menu::Menu;
use transition_application::boot_record::menu::parts::MenuParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct MenuDocument {
    path: String,
    header: String,
    entry_template: String,
    #[serde(default)]
    group_template: Option<String>,
    #[serde(default)]
    selection_template: Option<String>,
    #[serde(default)]
    environment: Option<EnvironmentDocument>,
}

impl From<MenuDocument> for Menu {
    fn from(document: MenuDocument) -> Self {
        let MenuDocument {
            path,
            header,
            entry_template,
            group_template,
            selection_template,
            environment,
        } = document;
        let parts = MenuParts {
            path,
            header,
            entry_template,
            group_template,
            selection_template,
            environment: environment.map(Into::into),
        };
        Self::from(parts)
    }
}
