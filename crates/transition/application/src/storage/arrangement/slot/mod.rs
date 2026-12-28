use transition_core_storage_arrangement::slot;

use crate::storage::arrangement::Arrangement;
use crate::storage::disk::extent::Extent;
use crate::storage::partition::type_code::TypeCode;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Slot {
    Partition { arrangement: Arrangement },
    Extension { extent: Extent, type_code: TypeCode },
}

impl Slot {
    #[must_use]
    pub fn extent(&self) -> Extent {
        match self {
            Self::Partition { arrangement } => arrangement.extent(),
            Self::Extension { extent, .. } => *extent,
        }
    }

    #[must_use]
    pub fn maybe_arrangement(&self) -> Option<&Arrangement> {
        match self {
            Self::Partition { arrangement } => Some(arrangement),
            Self::Extension { .. } => None,
        }
    }
}

impl From<slot::Slot> for Slot {
    fn from(slot: slot::Slot) -> Self {
        match slot {
            slot::Slot::Partition { arrangement } => Self::Partition {
                arrangement: arrangement.into(),
            },
            slot::Slot::Extension { extent, type_code } => Self::Extension {
                extent: extent.into(),
                type_code: type_code.into(),
            },
        }
    }
}
