use std::collections::BTreeMap;

use serde::Deserialize;
use transition_application::reference::reference_instance::ReferenceInstance;
use transition_application::reference::reference_instance::parts::ReferenceInstanceParts;

use crate::value_document::ValueDocument;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct InstanceDocument {
    entry_names: BTreeMap<String, String>,
    adapter: Option<String>,
    values: Vec<ValueDocument>,
}

impl From<InstanceDocument> for ReferenceInstance {
    fn from(document: InstanceDocument) -> Self {
        let InstanceDocument {
            entry_names,
            adapter,
            values,
        } = document;
        let setting_values = values.into_iter().map(Into::into).collect();
        Self::from(ReferenceInstanceParts {
            entry_names,
            adapter,
            values: setting_values,
        })
    }
}
