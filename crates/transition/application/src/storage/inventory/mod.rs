pub mod entry;
pub mod node;

use transition_core_storage_inventory::inventory;

use crate::storage::inventory::entry::Entry;
use crate::storage::table::designation::Designation;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Inventory {
    Absence,
    Table {
        designation: Designation,
        entries: Vec<Entry>,
    },
}

impl Inventory {
    #[must_use]
    pub fn entries(&self) -> &[Entry] {
        match self {
            Self::Absence => &[],
            Self::Table { entries, .. } => entries,
        }
    }

    #[must_use]
    pub fn maybe_designation(&self) -> Option<&Designation> {
        match self {
            Self::Absence => None,
            Self::Table { designation, .. } => Some(designation),
        }
    }
}

impl From<Inventory> for inventory::Inventory {
    fn from(inventory: Inventory) -> Self {
        match inventory {
            Inventory::Absence => Self::Absence,
            Inventory::Table {
                designation,
                entries,
            } => Self::Table {
                designation: designation.into(),
                entries: entries.into_iter().map(Into::into).collect(),
            },
        }
    }
}

impl From<inventory::Inventory> for Inventory {
    fn from(inventory: inventory::Inventory) -> Self {
        match inventory {
            inventory::Inventory::Absence => Self::Absence,
            inventory::Inventory::Table {
                designation,
                entries,
            } => Self::Table {
                designation: designation.into(),
                entries: entries.into_iter().map(Into::into).collect(),
            },
        }
    }
}
