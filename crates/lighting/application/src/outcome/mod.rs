pub mod parts;

use lighting_core_lighting::lighting_state::LightingState;

use crate::completion::Completion;
use crate::finding::Finding;
use parts::OutcomeParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Outcome {
    state: LightingState,
    findings: Vec<Finding>,
}

impl From<OutcomeParts> for Outcome {
    fn from(parts: OutcomeParts) -> Self {
        let OutcomeParts { state, findings } = parts;
        Self { state, findings }
    }
}

impl Outcome {
    #[must_use]
    pub fn state(&self) -> &LightingState {
        &self.state
    }

    #[must_use]
    pub fn findings(&self) -> &[Finding] {
        &self.findings
    }

    #[must_use]
    pub fn completion(&self) -> Completion {
        let omission_presence = self
            .findings
            .iter()
            .any(|finding| matches!(finding, Finding::Omission { .. }));
        if omission_presence {
            Completion::Omission
        } else {
            Completion::Entirety
        }
    }
}
