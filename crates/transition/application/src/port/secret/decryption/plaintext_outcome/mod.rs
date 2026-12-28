use super::plaintext_answer::PlaintextAnswer;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PlaintextOutcome {
    pub position: usize,
    pub answer: PlaintextAnswer,
}
