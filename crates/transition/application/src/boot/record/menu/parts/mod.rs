use super::environment::Environment;
use super::firmware::Firmware;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct MenuParts {
    pub path: String,
    pub header: String,
    pub entry_template: String,
    pub firmware: Option<Firmware>,
    pub group_template: Option<String>,
    pub selection_template: Option<String>,
    pub environment: Option<Environment>,
}
