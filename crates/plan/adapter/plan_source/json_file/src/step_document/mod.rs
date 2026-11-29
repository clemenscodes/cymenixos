use plan_core_plan::step::Step;
use plan_core_plan::step::StepParts;
use plan_core_plan::step::name::Name;
use serde::Deserialize;

use crate::invocation_document::InvocationDocument;
use crate::retry_document::RetryDocument;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize)]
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
