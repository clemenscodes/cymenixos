use super::location_answer::LocationAnswer;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct LocationOutcome {
    pub position: usize,
    pub answer: LocationAnswer,
}
