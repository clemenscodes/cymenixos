use lighting_core_lighting::lighting_state::LightingState;

use crate::finding::Finding;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct OutcomeParts {
    pub state: LightingState,
    pub findings: Vec<Finding>,
}
