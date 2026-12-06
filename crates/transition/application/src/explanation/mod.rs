pub mod explanation_outcome;
pub mod explanation_request;
pub mod parts;

use transition_core_reference::node_key::NodeKey;
use transition_core_reference::reference::Reference;
use transition_core_reference::reference_instance::ReferenceInstance;
use transition_core_reference::reference_node::ReferenceNode;

use crate::Error;
use crate::composition::Composition;
use crate::current_generation::CurrentGeneration;
use crate::error::state_error;
use crate::flavor_generation::FlavorGeneration;
use crate::port::reference_source::ReferenceSource;
use crate::port::state_store::StateStore;
use explanation_outcome::ExplanationOutcome;
use explanation_request::ExplanationRequest;
use parts::ExplanationParts;

const REFERENCE_FILE: &str = "reference.json";

pub struct Explanation<C: Composition> {
    state_store: C::StateStore,
    reference_source: C::ReferenceSource,
}

impl<C: Composition> From<ExplanationParts<C>> for Explanation<C> {
    fn from(parts: ExplanationParts<C>) -> Self {
        let ExplanationParts {
            state_store,
            reference_source,
        } = parts;
        Self {
            state_store,
            reference_source,
        }
    }
}

fn explanation_error(description: &impl ToString) -> Error {
    let description = description.to_string();
    Error::Explanation { description }
}

fn name_presence(segment: &str) -> bool {
    !(segment.starts_with('(') && segment.ends_with(')'))
}

fn root_presence(node: &ReferenceNode) -> bool {
    node.key()
        .split('.')
        .filter(|segment| name_presence(segment))
        .count()
        == 1
}

impl<C: Composition> Explanation<C> {
    pub fn try_explain(&self, request: &ExplanationRequest) -> Result<ExplanationOutcome, Error> {
        let generation = self.try_resolve_generation(request)?;
        let path = format!("{generation}/{REFERENCE_FILE}");
        let reference = self
            .reference_source
            .try_read_reference(&path)
            .map_err(|error| {
                let description = format!("{path}: {error}");
                explanation_error(&description)
            })?;
        let Some(key_text) = request.key.as_deref() else {
            let nodes = reference
                .nodes()
                .iter()
                .filter(|node| root_presence(node))
                .cloned()
                .collect();
            return Ok(ExplanationOutcome::Roots { nodes });
        };
        let requested = NodeKey::from(key_text);
        let node = Self::try_find_node(&reference, &requested)?;
        let instances: Vec<ReferenceInstance> = node
            .selected_instances(&requested)
            .into_iter()
            .cloned()
            .collect();
        let Some(adapter_name) = request.adapter.as_deref() else {
            return Ok(ExplanationOutcome::Node {
                node: node.clone(),
                instances,
            });
        };
        let adapter = node.maybe_adapter(adapter_name).cloned().ok_or_else(|| {
            let key = node.key();
            let description = format!("no adapter {adapter_name} of {key}");
            explanation_error(&description)
        })?;
        let adapter_instances = instances
            .into_iter()
            .filter(|instance| instance.maybe_adapter() == Some(adapter_name))
            .collect();
        Ok(ExplanationOutcome::Adapter {
            node: node.clone(),
            adapter,
            instances: adapter_instances,
        })
    }

    fn try_find_node<'reference>(
        reference: &'reference Reference,
        requested: &NodeKey,
    ) -> Result<&'reference ReferenceNode, Error> {
        reference.maybe_node(requested).ok_or_else(|| {
            let key = requested.text();
            let closest = reference.closest_key(requested);
            let description = format!("no node {key}, closest {closest}");
            explanation_error(&description)
        })
    }

    fn try_resolve_generation(&self, request: &ExplanationRequest) -> Result<String, Error> {
        if let Some(generation) = request.generation.as_deref() {
            return Ok(generation.to_owned());
        }
        let current_generation = self
            .state_store
            .try_read_current_generation()
            .map_err(|error| state_error(&error))?;
        match current_generation {
            CurrentGeneration::Absence => Err(Error::CurrentGenerationAbsence),
            CurrentGeneration::Presence { path } => {
                let flavor_generation = FlavorGeneration::try_from(path.as_str())?;
                Ok(flavor_generation.machine_generation().to_owned())
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use std::collections::BTreeMap;

    use transition_core_reference::reference::parts::ReferenceParts;
    use transition_core_reference::reference_adapter::ReferenceAdapter;
    use transition_core_reference::reference_adapter::parts::ReferenceAdapterParts;
    use transition_core_reference::reference_instance::parts::ReferenceInstanceParts;
    use transition_core_reference::reference_node::parts::ReferenceNodeParts;

    use super::*;
    use crate::fixture::composition::CompositionFixture;
    use crate::fixture::reference_source::ReferenceSourceFixture;
    use crate::fixture::state_store::StateStoreFixture;

    const MACHINE_GENERATION: &str = "/nix/store/machine-generation";

    fn instance(flavor: &str, adapter: &str) -> ReferenceInstance {
        ReferenceInstance::from(ReferenceInstanceParts {
            entry_names: BTreeMap::from([("flavor".to_owned(), flavor.to_owned())]),
            adapter: Some(adapter.to_owned()),
            values: Vec::new(),
        })
    }

    fn adapter(name: &str) -> ReferenceAdapter {
        ReferenceAdapter::from(ReferenceAdapterParts {
            name: name.to_owned(),
            description: None,
            settings: Vec::new(),
            dependencies: Vec::new(),
            receivers: Vec::new(),
        })
    }

    fn node(
        key: &str,
        adapters: Vec<ReferenceAdapter>,
        instances: Vec<ReferenceInstance>,
    ) -> ReferenceNode {
        ReferenceNode::from(ReferenceNodeParts {
            key: key.to_owned(),
            variant: "port".to_owned(),
            cardinality: None,
            cost: None,
            description: None,
            settings: Vec::new(),
            collection: Vec::new(),
            adapters,
            instances,
        })
    }

    fn reference() -> Reference {
        let shell_adapters = vec![adapter("zsh"), adapter("bash")];
        let shell_instances = vec![instance("desktop", "zsh"), instance("server", "bash")];
        Reference::from(ReferenceParts {
            nodes: vec![
                node("flavors.(flavor)", Vec::new(), Vec::new()),
                node("flavors.(flavor).session", Vec::new(), Vec::new()),
                node(
                    "flavors.(flavor).session.shell",
                    shell_adapters,
                    shell_instances,
                ),
                node("preferences.(user)", Vec::new(), Vec::new()),
                node("system", Vec::new(), Vec::new()),
            ],
        })
    }

    fn explanation_factory() -> Explanation<CompositionFixture> {
        let state_store = StateStoreFixture::default();
        let current_generation = format!("{MACHINE_GENERATION}/flavors/desktop");
        state_store.insert_current_generation(&current_generation);
        let mut reference_source = ReferenceSourceFixture::default();
        let path = format!("{MACHINE_GENERATION}/reference.json");
        let reference = reference();
        reference_source.insert_reference(&path, reference);
        Explanation::from(ExplanationParts {
            state_store,
            reference_source,
        })
    }

    fn request(key: Option<&str>, adapter: Option<&str>) -> ExplanationRequest {
        ExplanationRequest {
            generation: None,
            key: key.map(str::to_owned),
            adapter: adapter.map(str::to_owned),
        }
    }

    fn outcome_text(outcome: &ExplanationOutcome) -> Vec<String> {
        match outcome {
            ExplanationOutcome::Roots { nodes } => {
                nodes.iter().map(|node| node.key().to_owned()).collect()
            }
            ExplanationOutcome::Node { node, instances } => {
                let mut texts = vec![node.key().to_owned()];
                for instance in instances {
                    let adapter = instance.maybe_adapter().unwrap_or("none");
                    texts.push(adapter.to_owned());
                }
                texts
            }
            ExplanationOutcome::Adapter {
                node,
                adapter,
                instances,
            } => {
                let count = instances.len().to_string();
                vec![node.key().to_owned(), adapter.name().to_owned(), count]
            }
        }
    }

    #[test]
    fn without_a_key_the_outcome_is_the_roots_of_the_current_machine_generation() {
        let explanation = explanation_factory();
        let request = request(None, None);

        let outcome = explanation.try_explain(&request);

        let texts = outcome.as_ref().map(outcome_text);
        let expectation = vec![
            "flavors.(flavor)".to_owned(),
            "preferences.(user)".to_owned(),
            "system".to_owned(),
        ];
        assert_eq!(texts, Ok(expectation));
    }

    #[test]
    fn a_key_with_names_yields_its_node_with_the_instances_of_those_names() {
        let explanation = explanation_factory();
        let request = request(Some("flavors.server.session.shell"), None);

        let outcome = explanation.try_explain(&request);

        let texts = outcome.as_ref().map(outcome_text);
        let expectation = vec![
            "flavors.(flavor).session.shell".to_owned(),
            "bash".to_owned(),
        ];
        assert_eq!(texts, Ok(expectation));
    }

    #[test]
    fn a_key_and_an_adapter_yield_the_adapter_with_its_instances() {
        let explanation = explanation_factory();
        let request = request(Some("flavors.(flavor).session.shell"), Some("zsh"));

        let outcome = explanation.try_explain(&request);

        let texts = outcome.as_ref().map(outcome_text);
        let expectation = vec![
            "flavors.(flavor).session.shell".to_owned(),
            "zsh".to_owned(),
            "1".to_owned(),
        ];
        assert_eq!(texts, Ok(expectation));
    }

    #[test]
    fn an_unknown_key_names_the_closest_key() {
        let explanation = explanation_factory();
        let request = request(Some("flavors.desktop.foo"), None);

        let outcome = explanation.try_explain(&request);

        let expectation = Err(Error::Explanation {
            description: "no node flavors.desktop.foo, closest flavors.(flavor)".to_owned(),
        });
        assert_eq!(outcome, expectation);
    }

    #[test]
    fn an_unknown_adapter_names_the_key_of_its_node() {
        let explanation = explanation_factory();
        let request = request(Some("flavors.desktop.session.shell"), Some("foo"));

        let outcome = explanation.try_explain(&request);

        let expectation = Err(Error::Explanation {
            description: "no adapter foo of flavors.(flavor).session.shell".to_owned(),
        });
        assert_eq!(outcome, expectation);
    }

    #[test]
    fn a_generation_of_the_request_replaces_the_current_one() {
        let explanation = explanation_factory();
        let request = ExplanationRequest {
            generation: Some("/nix/store/other-generation".to_owned()),
            key: None,
            adapter: None,
        };

        let outcome = explanation.try_explain(&request);

        let expectation = Err(Error::Explanation {
            description: "/nix/store/other-generation/reference.json: \
                          /nix/store/other-generation/reference.json is absent"
                .to_owned(),
        });
        assert_eq!(outcome, expectation);
    }
}
