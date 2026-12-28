use alloc::string::String;

use crate::entry::Entry;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Operation {
    Removal { path: String },
    Creation { entry: Entry },
}
