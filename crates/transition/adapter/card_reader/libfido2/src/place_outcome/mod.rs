use crate::Error;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PlaceOutcome {
    pub position: usize,
    pub secrets: Result<Vec<String>, Error>,
}
