use serde::Deserialize;
use transition_application::reference::reference_adapter::ReferenceAdapter;
use transition_application::reference::reference_adapter::parts::ReferenceAdapterParts;

use crate::setting_document::SettingDocument;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct AdapterDocument {
    name: String,
    description: Option<String>,
    settings: Vec<SettingDocument>,
    dependencies: Vec<String>,
    realizations: Vec<String>,
}

impl From<AdapterDocument> for ReferenceAdapter {
    fn from(document: AdapterDocument) -> Self {
        let AdapterDocument {
            name,
            description,
            settings,
            dependencies,
            realizations: _,
        } = document;
        let setting_records = settings.into_iter().map(Into::into).collect();
        Self::from(ReferenceAdapterParts {
            name,
            description,
            settings: setting_records,
            dependencies,
        })
    }
}
