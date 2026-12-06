use transition_core_reference::reference_adapter::ReferenceAdapter;
use transition_core_reference::reference_instance::ReferenceInstance;
use transition_core_reference::reference_node::ReferenceNode;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum ExplanationOutcome {
    Roots {
        nodes: Vec<ReferenceNode>,
    },
    Node {
        node: ReferenceNode,
        instances: Vec<ReferenceInstance>,
    },
    Adapter {
        node: ReferenceNode,
        adapter: ReferenceAdapter,
        instances: Vec<ReferenceInstance>,
    },
}
