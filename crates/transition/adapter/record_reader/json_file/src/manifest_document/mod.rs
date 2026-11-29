use std::collections::BTreeMap;

use serde::Deserialize;
use transition_core_generation::cost::Cost;
use transition_core_generation::manifest_entry::ManifestEntry;
use transition_core_generation::manifest_entry::ManifestEntryParts;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum CostDocument {
    Activation,
    Reboot,
    Migration,
    Installation,
}

impl From<CostDocument> for Cost {
    fn from(document: CostDocument) -> Self {
        match document {
            CostDocument::Activation => Self::Activation,
            CostDocument::Reboot => Self::Reboot,
            CostDocument::Migration => Self::Migration,
            CostDocument::Installation => Self::Installation,
        }
    }
}

#[derive(Clone, Debug, PartialEq, Eq, Deserialize)]
pub struct ManifestDocument {
    port_name: String,
    adapter_name: String,
    digest: String,
    adapter_cost: CostDocument,
    #[serde(default)]
    setting_costs: BTreeMap<String, CostDocument>,
}

impl From<ManifestDocument> for ManifestEntry {
    fn from(document: ManifestDocument) -> Self {
        let ManifestDocument {
            port_name,
            adapter_name,
            digest,
            adapter_cost,
            setting_costs,
        } = document;
        let parts = ManifestEntryParts {
            port_name,
            adapter_name,
            digest,
            adapter_cost: adapter_cost.into(),
            setting_costs: setting_costs.into_values().map(Into::into).collect(),
        };
        Self::from(parts)
    }
}
