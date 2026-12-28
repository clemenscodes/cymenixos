use transition_core_storage_partition::preservation;

use crate::storage::size::Size;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub enum Preservation {
    Creation { size: Size },
    Foreign,
}

impl From<Preservation> for preservation::Preservation {
    fn from(preservation: Preservation) -> Self {
        match preservation {
            Preservation::Creation { size } => Self::Creation { size: size.into() },
            Preservation::Foreign => Self::Foreign,
        }
    }
}

impl From<preservation::Preservation> for Preservation {
    fn from(preservation: preservation::Preservation) -> Self {
        match preservation {
            preservation::Preservation::Creation { size } => Self::Creation { size: size.into() },
            preservation::Preservation::Foreign => Self::Foreign,
        }
    }
}
