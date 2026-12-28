use crate::Error;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct LocationOutcome {
    pub position: usize,
    pub secrets: Result<Vec<String>, Error>,
}
