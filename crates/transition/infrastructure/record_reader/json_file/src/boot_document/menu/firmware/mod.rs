use std::collections::BTreeMap;

use serde::Deserialize;
use transition_application::boot::record::menu::firmware::Firmware;
use transition_application::boot::record::menu::firmware::parts::FirmwareParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct FirmwareDocument {
    entry_template: String,
    flavors: BTreeMap<String, u8>,
    list_path: String,
}

impl From<FirmwareDocument> for Firmware {
    fn from(document: FirmwareDocument) -> Self {
        let FirmwareDocument {
            entry_template,
            flavors,
            list_path,
        } = document;
        let parts = FirmwareParts {
            entry_template,
            flavors,
            list_path,
        };
        Self::from(parts)
    }
}
