use crate::action::Action;
use crate::check::Check;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ControllerPlanParts {
    pub actions: Vec<Action>,
    pub check: Option<Check>,
    pub absent_mode_name: Option<String>,
}
