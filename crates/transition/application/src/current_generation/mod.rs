#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum CurrentGeneration {
    Absence,
    Presence { path: String },
}
