mod retry;

use plan_core_plan::step::Step;
use plan_core_plan::step::name::Name;
use plan_core_plan::step::parts::StepParts;
use serde::Deserialize;

use super::invocation::InvocationDocument;
use retry::RetryDocument;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct StepDocument {
    name: String,
    invocation: InvocationDocument,
    #[serde(default)]
    predecessors: Vec<String>,
    #[serde(default)]
    retry: Option<RetryDocument>,
}

impl From<StepDocument> for Step {
    fn from(document: StepDocument) -> Self {
        let StepDocument {
            name,
            invocation,
            predecessors,
            retry,
        } = document;
        let parts = StepParts {
            name: Name::from(name),
            invocation: invocation.into(),
            predecessors: predecessors.into_iter().map(Name::from).collect(),
            retry: retry.map(Into::into),
        };
        Self::from(parts)
    }
}
