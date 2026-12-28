use crate::storage::disk::Disk;
use crate::storage::inventory::Inventory;
use crate::storage::table::Table;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct LayoutParts<'parts> {
    pub table: &'parts Table,
    pub disk: Disk,
    pub inventory: &'parts Inventory,
}
