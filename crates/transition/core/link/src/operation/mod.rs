use crate::link::Link;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Operation {
    Creation { link: Link },
    Replacement { link: Link },
    Removal { path: String },
}
