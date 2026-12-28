use crate::finding::Finding;
use crate::lighting_state::LightingState;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct OutcomeParts {
    pub state: LightingState,
    pub findings: Vec<Finding>,
}
