use alloc::vec::Vec;

use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

use crate::observation::Observation;
use crate::state::State;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Verdict {
    Agreement,
    Absence,
    Contradiction,
    Incompleteness,
    Growth,
}

impl From<&[Observation]> for Verdict {
    fn from(observations: &[Observation]) -> Self {
        let states: Vec<State> = observations.iter().map(Observation::state).collect();
        if states.contains(&State::Contradiction) {
            return Self::Contradiction;
        }
        if states.contains(&State::Absent) {
            let creation_presence = observations.iter().any(|observation| {
                matches!(
                    observation,
                    Observation::Creation {
                        state: State::Present | State::Growth,
                        ..
                    }
                )
            });
            return if creation_presence {
                Self::Incompleteness
            } else {
                Self::Absence
            };
        }
        if states.contains(&State::Growth) {
            Self::Growth
        } else {
            Self::Agreement
        }
    }
}

impl Layer for Verdict {
    type Layer = DomainLayer;
}

impl ValueObject for Verdict {}

#[cfg(test)]
mod tests {
    use super::*;
    use transition_core_storage_inventory::node::Node;
    use transition_core_storage_partition::name::Name;

    fn creation(state: State) -> Observation {
        let name = Name::from("root");
        Observation::Creation { name, state }
    }

    fn foreign(state: State) -> Observation {
        let name = Name::from("windows");
        Observation::Foreign { name, state }
    }

    #[test]
    fn every_partition_present_is_an_agreement() {
        let observations = [creation(State::Present), foreign(State::Present)];

        let verdict = Verdict::from(observations.as_slice());

        assert_eq!(verdict, Verdict::Agreement);
    }

    #[test]
    fn every_created_partition_absent_is_an_absence_beside_a_present_foreign_partition() {
        let observations = [creation(State::Absent), foreign(State::Present)];

        let verdict = Verdict::from(observations.as_slice());

        assert_eq!(verdict, Verdict::Absence);
    }

    #[test]
    fn a_contradiction_outweighs_every_other_state() {
        let node = Node::from("/dev/vda9");
        let observations = [
            creation(State::Present),
            creation(State::Absent),
            Observation::Node {
                node,
                state: State::Contradiction,
            },
        ];

        let verdict = Verdict::from(observations.as_slice());

        assert_eq!(verdict, Verdict::Contradiction);
    }

    #[test]
    fn some_present_and_some_absent_is_an_incompleteness() {
        let observations = [creation(State::Growth), creation(State::Absent)];

        let verdict = Verdict::from(observations.as_slice());

        assert_eq!(verdict, Verdict::Incompleteness);
    }

    #[test]
    fn growth_beside_presence_is_a_growth() {
        let observations = [creation(State::Present), creation(State::Growth)];

        let verdict = Verdict::from(observations.as_slice());

        assert_eq!(verdict, Verdict::Growth);
    }

    #[test]
    fn a_missing_foreign_partition_is_a_contradiction() {
        let observations = [creation(State::Absent), foreign(State::Contradiction)];

        let verdict = Verdict::from(observations.as_slice());

        assert_eq!(verdict, Verdict::Contradiction);
    }
}
