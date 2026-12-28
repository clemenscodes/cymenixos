use core::fmt;

use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum State {
    Present,
    Absent,
    Growth,
    Contradiction,
}

impl fmt::Display for State {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Present => formatter.write_str("present"),
            Self::Absent => formatter.write_str("absent"),
            Self::Growth => formatter.write_str("growth"),
            Self::Contradiction => formatter.write_str("contradiction"),
        }
    }
}

impl Layer for State {
    type Layer = DomainLayer;
}

impl ValueObject for State {}

#[cfg(test)]
mod tests {
    use super::*;
    use alloc::string::String;
    use alloc::string::ToString;
    use alloc::vec;
    use alloc::vec::Vec;

    #[test]
    fn a_state_shows_its_word() {
        let states = [
            State::Present,
            State::Absent,
            State::Growth,
            State::Contradiction,
        ];

        let texts: Vec<String> = states.iter().map(State::to_string).collect();

        assert_eq!(texts, vec!["present", "absent", "growth", "contradiction"]);
    }
}
