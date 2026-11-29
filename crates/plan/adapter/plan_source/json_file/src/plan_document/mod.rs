use plan_core_plan::plan::Plan;
use plan_core_plan::plan::PlanParts;
use serde::Deserialize;

use crate::invocation_document::InvocationDocument;
use crate::step_document::StepDocument;

#[derive(Clone, Debug, PartialEq, Eq, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct PlanDocument {
    #[serde(default)]
    steps: Vec<StepDocument>,
    #[serde(default)]
    handoff: Option<InvocationDocument>,
    #[serde(default)]
    rescue: Option<InvocationDocument>,
}

impl From<PlanDocument> for Plan {
    fn from(document: PlanDocument) -> Self {
        let PlanDocument {
            steps,
            handoff,
            rescue,
        } = document;
        let parts = PlanParts {
            steps: steps.into_iter().map(Into::into).collect(),
            handoff: handoff.map(Into::into),
            rescue: rescue.map(Into::into),
        };
        Self::from(parts)
    }
}
