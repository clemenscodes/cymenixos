use super::assertion_outcome::AssertionOutcome;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct DeviceOutcome {
    pub position: usize,
    pub assertion: AssertionOutcome,
}
