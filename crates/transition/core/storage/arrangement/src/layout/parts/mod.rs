use domain_driven_design_application::layer::DomainLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::value_object::ValueObject;
use transition_core_storage_disk::disk::Disk;
use transition_core_storage_inventory::inventory::Inventory;
use transition_core_storage_table::table::Table;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy)]
pub struct LayoutParts<'source> {
    pub table: &'source Table,
    pub disk: Disk,
    pub inventory: &'source Inventory,
}

impl Layer for LayoutParts<'_> {
    type Layer = DomainLayer;
}

impl ValueObject for LayoutParts<'_> {}
