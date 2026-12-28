pub mod parts;

use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

use crate::action::Action;
use crate::layer_state::LayerState;
use crate::report::Report;
use parts::SettlementParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct Settlement {
    action: Action,
    state: LayerState,
    report: Option<Report>,
}

impl Layer for Settlement {
    type Layer = DomainLayer;
}

impl ValueObject for Settlement {}

impl From<SettlementParts> for Settlement {
    fn from(parts: SettlementParts) -> Self {
        let SettlementParts {
            action,
            state,
            report,
        } = parts;
        Self {
            action,
            state,
            report,
        }
    }
}

impl Settlement {
    #[must_use]
    pub fn action(&self) -> Action {
        self.action
    }

    #[must_use]
    pub fn state(&self) -> LayerState {
        self.state
    }

    #[must_use]
    pub fn maybe_report(&self) -> Option<Report> {
        self.report
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_settlement_retains_its_action_its_state_and_its_report() {
        let parts = SettlementParts {
            action: Action::Creation,
            state: LayerState::Fresh,
            report: Some(Report::Created),
        };

        let settlement = Settlement::from(parts);

        assert_eq!(settlement.action(), Action::Creation);
        assert_eq!(settlement.state(), LayerState::Fresh);
        assert_eq!(settlement.maybe_report(), Some(Report::Created));
    }
}
