use crate::storage::declaration::serial::Serial;
use crate::storage::loss::content::Content;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct LossParts {
    pub serial: Serial,
    pub contents: Vec<Content>,
}
