use core::fmt;

use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;
use transition_core_storage_inventory::node::Node;
use transition_core_storage_partition::name::Name;

use crate::state::State;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Observation {
    Creation { name: Name, state: State },
    Foreign { name: Name, state: State },
    Node { node: Node, state: State },
}

impl Observation {
    #[must_use]
    pub fn state(&self) -> State {
        match self {
            Self::Creation { state, .. }
            | Self::Foreign { state, .. }
            | Self::Node { state, .. } => *state,
        }
    }
}

impl fmt::Display for Observation {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Creation { name, state } | Self::Foreign { name, state } => {
                write!(formatter, "{name} {state}")
            }
            Self::Node { node, state } => write!(formatter, "{node} {state}"),
        }
    }
}

impl Layer for Observation {
    type Layer = DomainLayer;
}

impl ValueObject for Observation {}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::string::String;
    use alloc::string::ToString;
    use alloc::vec;
    use alloc::vec::Vec;

    #[test]
    fn an_observation_shows_its_subject_and_its_state() {
        let observations = [
            Observation::Creation {
                name: Name::from("root"),
                state: State::Growth,
            },
            Observation::Node {
                node: Node::from("/dev/vda7"),
                state: State::Contradiction,
            },
        ];

        let lines: Vec<String> = observations.iter().map(Observation::to_string).collect();

        assert_eq!(lines, vec!["root growth", "/dev/vda7 contradiction"]);
    }
}
