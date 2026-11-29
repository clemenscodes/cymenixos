use crate::cost::Cost;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ManifestEntry {
    port_name: String,
    adapter_name: String,
    digest: String,
    adapter_cost: Cost,
    setting_costs: Vec<Cost>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ManifestEntryParts {
    pub port_name: String,
    pub adapter_name: String,
    pub digest: String,
    pub adapter_cost: Cost,
    pub setting_costs: Vec<Cost>,
}

impl From<ManifestEntryParts> for ManifestEntry {
    fn from(parts: ManifestEntryParts) -> Self {
        let ManifestEntryParts {
            port_name,
            adapter_name,
            digest,
            adapter_cost,
            setting_costs,
        } = parts;
        Self {
            port_name,
            adapter_name,
            digest,
            adapter_cost,
            setting_costs,
        }
    }
}

impl ManifestEntry {
    #[must_use]
    pub fn port_name(&self) -> &str {
        &self.port_name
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
