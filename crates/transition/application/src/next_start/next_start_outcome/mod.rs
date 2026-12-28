use crate::port::privilege_elevation::TransitionStatus;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum NextStartOutcome {
    Selection { entry: String },
    Elevation { status: TransitionStatus },
}
