use domain_driven_design_application::domain::DomainService;
use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;

use crate::layer_state::LayerState;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct Combination;

impl Layer for Combination {
    type Layer = DomainLayer;
}

impl DomainService for Combination {}

impl Combination {
    #[must_use]
    pub fn combine_states(self, states: &[LayerState]) -> LayerState {
        let blocked_presence = states.iter().any(|state| {
            matches!(
                state,
                LayerState::Contradiction | LayerState::Unknown | LayerState::Locked
            )
        });
        if blocked_presence {
            return LayerState::Unknown;
        }
        if states.contains(&LayerState::Missing) {
            return LayerState::Missing;
        }
        let fresh_completeness =
            !states.is_empty() && states.iter().all(|state| *state == LayerState::Fresh);
        if fresh_completeness {
            return LayerState::Fresh;
        }
        let ranking = [
            LayerState::Incomplete,
            LayerState::Grown,
            LayerState::Growth,
        ];
        ranking
            .into_iter()
            .find(|ranked_state| states.contains(ranked_state))
            .unwrap_or(LayerState::Present)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_contradiction_on_one_disk_leaves_the_partition_unknown() {
        let states = [LayerState::Present, LayerState::Contradiction];

        let state = Combination.combine_states(&states);

        assert_eq!(state, LayerState::Unknown);
    }

    #[test]
    fn a_table_missing_on_one_disk_leaves_the_partition_missing() {
        let states = [LayerState::Fresh, LayerState::Missing];

        let state = Combination.combine_states(&states);

        assert_eq!(state, LayerState::Missing);
    }

    #[test]
    fn a_partition_is_fresh_only_where_every_table_is_fresh() {
        let fresh_states = [LayerState::Fresh, LayerState::Fresh];
        let mixed_states = [LayerState::Fresh, LayerState::Present];

        let fresh = Combination.combine_states(&fresh_states);
        let mixed = Combination.combine_states(&mixed_states);

        assert_eq!(fresh, LayerState::Fresh);
        assert_eq!(mixed, LayerState::Present);
    }

    #[test]
    fn an_incomplete_table_ranks_before_a_grown_and_a_growing_one() {
        let states = [
            LayerState::Growth,
            LayerState::Grown,
            LayerState::Incomplete,
        ];

        let state = Combination.combine_states(&states);

        assert_eq!(state, LayerState::Incomplete);
    }

    #[test]
    fn a_grown_table_ranks_before_a_growing_one() {
        let states = [LayerState::Growth, LayerState::Grown];

        let state = Combination.combine_states(&states);

        assert_eq!(state, LayerState::Grown);
    }
}
