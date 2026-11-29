pub mod name;

use crate::invocation::Invocation;
use crate::retry::Retry;
use name::Name;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Step {
    name: Name,
    invocation: Invocation,
    predecessors: Vec<Name>,
    retry: Option<Retry>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct StepParts {
    pub name: Name,
    pub invocation: Invocation,
    pub predecessors: Vec<Name>,
    pub retry: Option<Retry>,
}

impl From<StepParts> for Step {
    fn from(parts: StepParts) -> Self {
        let StepParts {
            name,
            invocation,
            predecessors,
            retry,
        } = parts;
        Self {
            name,
            invocation,
            predecessors,
            retry,
        }
    }
}

impl Step {
    #[must_use]
    pub fn name(&self) -> &Name {
        &self.name
    }

    #[must_use]
    pub fn invocation(&self) -> &Invocation {
        &self.invocation
    }

    #[must_use]
    pub fn predecessors(&self) -> &[Name] {
        &self.predecessors
    }

    #[must_use]
    pub fn maybe_retry(&self) -> Option<&Retry> {
        self.retry.as_ref()
    }
}
