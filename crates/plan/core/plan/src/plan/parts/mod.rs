use crate::invocation::Invocation;
use crate::step::Step;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PlanParts {
    pub steps: Vec<Step>,
    pub handoff: Option<Invocation>,
    pub rescue: Option<Invocation>,
}
