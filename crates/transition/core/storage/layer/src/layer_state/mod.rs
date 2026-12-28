pub mod reachability;

use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

use reachability::Reachability;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum LayerState {
    Present,
    Fresh,
    Missing,
    Incomplete,
    Growth,
    Grown,
    Contradiction,
    Unknown,
    Locked,
}

impl Layer for LayerState {
    type Layer = DomainLayer;
}

impl ValueObject for LayerState {}

impl LayerState {
    #[must_use]
    pub fn reachability(self) -> Reachability {
        match self {
            Self::Present | Self::Fresh | Self::Incomplete | Self::Growth | Self::Grown => {
                Reachability::Reachable
            }
            Self::Missing | Self::Contradiction | Self::Unknown | Self::Locked => {
                Reachability::Unreachable
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_layer_that_exists_or_was_just_created_is_reachable() {
        let states = [
            LayerState::Present,
            LayerState::Fresh,
            LayerState::Incomplete,
            LayerState::Growth,
            LayerState::Grown,
        ];

        let reachabilities = states.map(LayerState::reachability);

        assert_eq!(reachabilities, [Reachability::Reachable; 5]);
    }

    #[test]
    fn a_missing_contradicting_unknown_or_locked_layer_is_unreachable() {
        let states = [
            LayerState::Missing,
            LayerState::Contradiction,
            LayerState::Unknown,
            LayerState::Locked,
        ];

        let reachabilities = states.map(LayerState::reachability);

        assert_eq!(reachabilities, [Reachability::Unreachable; 4]);
    }
}
