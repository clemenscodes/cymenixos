pub mod parts;

use transition_core_generation::manifest_entry;

use crate::generation::cost::Cost;
use parts::ManifestEntryParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ManifestEntry {
    instance_path: String,
    adapter_name: String,
    digest: String,
    adapter_cost: Cost,
    setting_costs: Vec<Cost>,
}

impl From<ManifestEntryParts> for ManifestEntry {
    fn from(parts: ManifestEntryParts) -> Self {
        let ManifestEntryParts {
            instance_path,
            adapter_name,
            digest,
            adapter_cost,
            setting_costs,
        } = parts;
        Self {
            instance_path,
            adapter_name,
            digest,
            adapter_cost,
            setting_costs,
        }
    }
}

impl ManifestEntry {
    #[must_use]
    pub fn instance_path(&self) -> &str {
        &self.instance_path
    }

    #[must_use]
    pub fn adapter_name(&self) -> &str {
        &self.adapter_name
    }

    #[must_use]
    pub fn digest(&self) -> &str {
        &self.digest
    }

    #[must_use]
    pub fn adapter_cost(&self) -> Cost {
        self.adapter_cost
    }

    #[must_use]
    pub fn setting_cost(&self) -> Cost {
        self.setting_costs
            .iter()
            .copied()
            .max()
            .unwrap_or(Cost::Activation)
    }
}

impl From<ManifestEntry> for manifest_entry::ManifestEntry {
    fn from(manifest_entry: ManifestEntry) -> Self {
        let ManifestEntry {
            instance_path,
            adapter_name,
            digest,
            adapter_cost,
            setting_costs,
        } = manifest_entry;
        Self::from(manifest_entry::parts::ManifestEntryParts {
            instance_path,
            adapter_name,
            digest,
            adapter_cost: adapter_cost.into(),
            setting_costs: setting_costs.into_iter().map(Into::into).collect(),
        })
    }
}
