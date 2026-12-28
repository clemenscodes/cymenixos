use transition_core_storage_arrangement::layout;
use transition_core_storage_disk::disk;
use transition_core_storage_inventory::inventory;
use transition_core_storage_table::table;

use crate::storage::arrangement::layout::parts::LayoutParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub(crate) struct LayoutSource {
    table: table::Table,
    disk: disk::Disk,
    inventory: inventory::Inventory,
}

impl From<LayoutParts<'_>> for LayoutSource {
    fn from(parts: LayoutParts<'_>) -> Self {
        let LayoutParts {
            table,
            disk,
            inventory,
        } = parts;
        Self {
            table: table.clone().into(),
            disk: disk.into(),
            inventory: inventory.clone().into(),
        }
    }
}

impl LayoutSource {
    pub(crate) fn parts(&self) -> layout::parts::LayoutParts<'_> {
        layout::parts::LayoutParts {
            table: &self.table,
            disk: self.disk,
            inventory: &self.inventory,
        }
    }
}
