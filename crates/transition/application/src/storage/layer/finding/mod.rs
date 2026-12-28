use transition_core_storage_layer::finding;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Finding {
    Presence,
    Absence,
    Incompleteness,
    Migration,
    Contradiction,
}

impl From<Finding> for finding::Finding {
    fn from(finding: Finding) -> Self {
        match finding {
            Finding::Presence => Self::Presence,
            Finding::Absence => Self::Absence,
            Finding::Incompleteness => Self::Incompleteness,
            Finding::Migration => Self::Migration,
            Finding::Contradiction => Self::Contradiction,
        }
    }
}

impl From<finding::Finding> for Finding {
    fn from(finding: finding::Finding) -> Self {
        match finding {
            finding::Finding::Presence => Self::Presence,
            finding::Finding::Absence => Self::Absence,
            finding::Finding::Incompleteness => Self::Incompleteness,
            finding::Finding::Migration => Self::Migration,
            finding::Finding::Contradiction => Self::Contradiction,
        }
    }
}
