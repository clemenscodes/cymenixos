use transition_core_entry::operation;

use crate::entry::Entry;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Operation {
    Removal { path: String },
    Creation { entry: Entry },
}

impl From<operation::Operation> for Operation {
    fn from(operation: operation::Operation) -> Self {
        match operation {
            operation::Operation::Removal { path } => Self::Removal { path },
            operation::Operation::Creation { entry } => Self::Creation {
                entry: entry.into(),
            },
        }
    }
}
