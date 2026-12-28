pub mod parts;

use transition_core_reference::key_resolution::KeyResolution;

use crate::reference::node_key::NodeKey;
use crate::reference::reference_adapter::ReferenceAdapter;
use crate::reference::reference_instance::ReferenceInstance;
use crate::reference::setting_record::SettingRecord;
use parts::ReferenceNodeParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ReferenceNode {
    key: String,
    variant: String,
    cardinality: Option<String>,
    cost: Option<String>,
    description: Option<String>,
    settings: Vec<SettingRecord>,
    collection: Vec<SettingRecord>,
    adapters: Vec<ReferenceAdapter>,
    instances: Vec<ReferenceInstance>,
}

impl From<ReferenceNodeParts> for ReferenceNode {
    fn from(parts: ReferenceNodeParts) -> Self {
        let ReferenceNodeParts {
            key,
            variant,
            cardinality,
            cost,
            description,
            settings,
            collection,
            adapters,
            instances,
        } = parts;
        Self {
            key,
            variant,
            cardinality,
            cost,
            description,
            settings,
            collection,
            adapters,
            instances,
        }
    }
}

impl ReferenceNode {
    #[must_use]
    pub fn key(&self) -> &str {
        &self.key
    }

    #[must_use]
    pub fn variant(&self) -> &str {
        &self.variant
    }

    #[must_use]
    pub fn maybe_cardinality(&self) -> Option<&str> {
        self.cardinality.as_deref()
    }

    #[must_use]
    pub fn maybe_cost(&self) -> Option<&str> {
        self.cost.as_deref()
    }

    #[must_use]
    pub fn maybe_description(&self) -> Option<&str> {
        self.description.as_deref()
    }

    #[must_use]
    pub fn settings(&self) -> &[SettingRecord] {
        &self.settings
    }

    #[must_use]
    pub fn collection(&self) -> &[SettingRecord] {
        &self.collection
    }

    #[must_use]
    pub fn adapters(&self) -> &[ReferenceAdapter] {
        &self.adapters
    }

    #[must_use]
    pub fn instances(&self) -> &[ReferenceInstance] {
        &self.instances
    }

    #[must_use]
    pub fn maybe_adapter(&self, name: &str) -> Option<&ReferenceAdapter> {
        self.adapters.iter().find(|adapter| adapter.name() == name)
    }

    #[must_use]
    pub fn selected_instances(&self, requested: &NodeKey) -> Vec<&ReferenceInstance> {
        let names = KeyResolution::entry_names(&self.key, &requested.clone().into());
        self.instances
            .iter()
            .filter(|instance| instance.selection_presence(&names))
            .collect()
    }
}

#[cfg(test)]
mod tests {
    use std::collections::BTreeMap;

    use super::*;
    use crate::reference::reference_instance::parts::ReferenceInstanceParts;

    fn instance(flavor: &str, adapter: &str) -> ReferenceInstance {
        ReferenceInstance::from(ReferenceInstanceParts {
            entry_names: BTreeMap::from([("flavor".to_owned(), flavor.to_owned())]),
            adapter: Some(adapter.to_owned()),
            values: Vec::new(),
        })
    }

    fn shell_node() -> ReferenceNode {
        ReferenceNode::from(ReferenceNodeParts {
            key: "flavors.(flavor).session.shell".to_owned(),
            variant: "port".to_owned(),
            cardinality: Some("One".to_owned()),
            cost: None,
            description: None,
            settings: Vec::new(),
            collection: Vec::new(),
            adapters: Vec::new(),
            instances: vec![instance("desktop", "zsh"), instance("server", "bash")],
        })
    }

    #[test]
    fn an_instance_is_selected_by_the_names_of_its_entries() {
        let node = shell_node();
        let requested = NodeKey::from("flavors.server.session.shell");

        let adapters: Vec<Option<&str>> = node
            .selected_instances(&requested)
            .into_iter()
            .map(ReferenceInstance::maybe_adapter)
            .collect();

        assert_eq!(adapters, vec![Some("bash")]);
    }

    #[test]
    fn a_key_with_its_placeholders_selects_every_instance() {
        let node = shell_node();
        let requested = NodeKey::from("flavors.(flavor).session.shell");

        let count = node.selected_instances(&requested).len();

        assert_eq!(count, 2);
    }
}
