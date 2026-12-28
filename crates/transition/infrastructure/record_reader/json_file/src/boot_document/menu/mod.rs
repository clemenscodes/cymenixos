pub mod environment;
pub mod firmware;

use serde::Deserialize;
use transition_application::boot::record::menu::Menu;
use transition_application::boot::record::menu::parts::MenuParts;

use environment::EnvironmentDocument;
use firmware::FirmwareDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct MenuDocument {
    path: String,
    header: String,
    entry_template: String,
    #[serde(default)]
    firmware: Option<FirmwareDocument>,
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
            firmware,
            group_template,
            selection_template,
            environment,
        } = document;
        let parts = MenuParts {
            path,
            header,
            entry_template,
            firmware: firmware.map(Into::into),
            group_template,
            selection_template,
            environment: environment.map(Into::into),
        };
        Self::from(parts)
    }
}
