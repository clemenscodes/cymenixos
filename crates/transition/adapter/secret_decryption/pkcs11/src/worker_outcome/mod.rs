use crate::error::Error;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct WorkerOutcome {
    pub position: usize,
    pub plaintext: Result<String, Error>,
}
