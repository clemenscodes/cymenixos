mod cost;
mod setting_costs;

use serde::Deserialize;
use transition_application::generation::manifest_entry::ManifestEntry;
use transition_application::generation::manifest_entry::parts::ManifestEntryParts;

use cost::CostDocument;
use setting_costs::SettingCostsDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
pub struct InstanceDocument {
    instance_path: String,
    adapter_name: String,
    digest: String,
    adapter_cost: CostDocument,
    #[serde(default)]
    setting_costs: SettingCostsDocument,
}

impl From<InstanceDocument> for ManifestEntry {
    fn from(document: InstanceDocument) -> Self {
        let InstanceDocument {
            instance_path,
            adapter_name,
            digest,
            adapter_cost,
            setting_costs,
        } = document;
        let parts = ManifestEntryParts {
            instance_path,
            adapter_name,
            digest,
            adapter_cost: adapter_cost.into(),
            setting_costs: setting_costs.into(),
        };
        Self::from(parts)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_manifest_entry_names_the_path_of_its_instance() {
        let text = r#"{"instance_path": "flavors.console.startup.kernel", "adapter_name": "linux", "digest": "a", "adapter_cost": "reboot", "setting_costs": {"port": {"parameters": "activation"}, "adapter": {}}}"#;

        let document: Result<InstanceDocument, serde_json::Error> = serde_json::from_str(text);

        let entry = document
            .map(ManifestEntry::from)
            .map_err(|error| error.to_string());
        let instance_path = entry.as_ref().map(ManifestEntry::instance_path);
        assert_eq!(instance_path, Ok("flavors.console.startup.kernel"));
    }
}
