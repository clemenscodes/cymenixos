pub mod parts;

use crate::action::Action;
use crate::check::Check;
use parts::ControllerPlanParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ControllerPlan {
    actions: Vec<Action>,
    check: Option<Check>,
    absent_mode_name: Option<String>,
}

impl From<ControllerPlanParts> for ControllerPlan {
    fn from(parts: ControllerPlanParts) -> Self {
        let ControllerPlanParts {
            actions,
            check,
            absent_mode_name,
        } = parts;
        Self {
            actions,
            check,
            absent_mode_name,
        }
    }
}

impl ControllerPlan {
    #[must_use]
    pub fn actions(&self) -> &[Action] {
        &self.actions
    }

    #[must_use]
    pub fn maybe_check(&self) -> Option<&Check> {
        self.check.as_ref()
    }

    #[must_use]
    pub fn maybe_absent_mode_name(&self) -> Option<&str> {
        self.absent_mode_name.as_deref()
    }
}
