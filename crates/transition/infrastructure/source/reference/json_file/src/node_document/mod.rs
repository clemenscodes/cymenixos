use serde::Deserialize;
use transition_application::reference::reference_node::ReferenceNode;
use transition_application::reference::reference_node::parts::ReferenceNodeParts;

use crate::adapter_document::AdapterDocument;
use crate::instance_document::InstanceDocument;
use crate::setting_document::SettingDocument;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct NodeDocument {
    key: String,
    path: Vec<String>,
    variant: String,
    cardinality: Option<String>,
    cost: Option<String>,
    description: Option<String>,
    settings: Vec<SettingDocument>,
    collection: Vec<SettingDocument>,
    adapters: Vec<AdapterDocument>,
    #[serde(default)]
    instances: Vec<InstanceDocument>,
}

impl From<NodeDocument> for ReferenceNode {
    fn from(document: NodeDocument) -> Self {
        let NodeDocument {
            key,
            path: _,
            variant,
            cardinality,
            cost,
            description,
            settings,
            collection,
            adapters,
            instances,
        } = document;
        let setting_records = settings.into_iter().map(Into::into).collect();
        let collection_records = collection.into_iter().map(Into::into).collect();
        let reference_adapters = adapters.into_iter().map(Into::into).collect();
        let reference_instances = instances.into_iter().map(Into::into).collect();
        Self::from(ReferenceNodeParts {
            key,
            variant,
            cardinality,
            cost,
            description,
            settings: setting_records,
            collection: collection_records,
            adapters: reference_adapters,
            instances: reference_instances,
        })
    }
}
