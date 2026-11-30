use crate::invocation::Invocation;
use crate::retry::Retry;
use crate::step::name::Name;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct StepParts {
    pub name: Name,
    pub invocation: Invocation,
    pub predecessors: Vec<Name>,
    pub retry: Option<Retry>,
}
