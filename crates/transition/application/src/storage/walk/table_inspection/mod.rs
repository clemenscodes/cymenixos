use domain_driven_design_core::layer::ApplicationLayer;
use domain_driven_design_core::layer::Layer;
use transition_core_storage_inventory::inventory::Inventory;
use transition_core_storage_layer::finding::Finding;
use transition_core_storage_partition::name::Name;

pub(crate) struct TableInspection {
    pub(crate) finding: Finding,
    pub(crate) inventory: Inventory,
    pub(crate) absent_names: Vec<Name>,
}

impl Layer for TableInspection {
    type Layer = ApplicationLayer;
}
