use std::collections::BTreeMap;

use serde::Deserialize;
use transition_application::generation::cost::Cost;

use super::cost::CostDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default, Deserialize)]
pub struct SettingCostsDocument {
    #[serde(default)]
    port: BTreeMap<String, CostDocument>,
    #[serde(default)]
    adapter: BTreeMap<String, CostDocument>,
}

impl From<SettingCostsDocument> for Vec<Cost> {
    fn from(document: SettingCostsDocument) -> Self {
        let SettingCostsDocument { port, adapter } = document;
        port.into_values()
            .chain(adapter.into_values())
            .map(Cost::from)
            .collect()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_setting_of_the_port_and_one_of_the_adapter_retain_both_costs() {
        let text = r#"{"port": {"package": "reboot"}, "adapter": {"package": "activation"}}"#;

        let document: Result<SettingCostsDocument, serde_json::Error> = serde_json::from_str(text);

        let costs = document
            .map(Vec::<Cost>::from)
            .map_err(|error| error.to_string());
        assert_eq!(costs, Ok(vec![Cost::Reboot, Cost::Activation]));
    }
}
