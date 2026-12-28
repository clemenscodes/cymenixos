use transition_core_storage_table::scheme::slots;

use crate::storage::partition::type_code::TypeCode;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Slots {
    Unbounded,
    Bounded {
        slot_count: usize,
        extension: TypeCode,
    },
}

impl From<Slots> for slots::Slots {
    fn from(slots: Slots) -> Self {
        match slots {
            Slots::Unbounded => Self::Unbounded,
            Slots::Bounded {
                slot_count,
                extension,
            } => Self::Bounded {
                slot_count,
                extension: extension.into(),
            },
        }
    }
}

impl From<slots::Slots> for Slots {
    fn from(slots: slots::Slots) -> Self {
        match slots {
            slots::Slots::Unbounded => Self::Unbounded,
            slots::Slots::Bounded {
                slot_count,
                extension,
            } => Self::Bounded {
                slot_count,
                extension: extension.into(),
            },
        }
    }
}
