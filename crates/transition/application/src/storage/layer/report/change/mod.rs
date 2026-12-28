use transition_core_storage_layer::report::change;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Change {
    Sameness,
    Alteration,
}

impl From<change::Change> for Change {
    fn from(change: change::Change) -> Self {
        match change {
            change::Change::Sameness => Self::Sameness,
            change::Change::Alteration => Self::Alteration,
        }
    }
}
