use core::fmt;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum TransitionKind {
    Switch,
    Boot,
}

impl fmt::Display for TransitionKind {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Switch => formatter.write_str("switch"),
            Self::Boot => formatter.write_str("boot"),
        }
    }
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ElevatedTransition {
    pub kind: TransitionKind,
    pub generation: String,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ElevatedSelection {
    pub flavor: String,
    pub ordinal: Option<usize>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum TransitionStatus {
    Success,
    Refusal { status: u8 },
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Privilege {
    Account,
    Root,
}

pub trait PrivilegeElevation {
    type Error: core::error::Error;

    fn try_elevate_transition(
        &self,
        transition: &ElevatedTransition,
    ) -> Result<TransitionStatus, Self::Error>;

    fn try_elevate_selection(
        &self,
        selection: &ElevatedSelection,
    ) -> Result<TransitionStatus, Self::Error>;

    fn try_read_privilege(&self) -> Result<Privilege, Self::Error>;
}
