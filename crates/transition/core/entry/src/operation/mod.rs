use crate::entry::Entry;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Operation {
    Removal { path: String },
    Placement { entry: Entry },
}
