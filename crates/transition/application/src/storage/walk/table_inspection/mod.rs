use domain_driven_design_application::layer::ApplicationLayer;
use domain_driven_design_application::layer::Layer;

use crate::storage::inventory::Inventory;
use crate::storage::layer::finding::Finding;
use crate::storage::partition::name::Name;

pub(crate) struct TableInspection {
    pub(crate) finding: Finding,
    pub(crate) inventory: Inventory,
    pub(crate) absent_names: Vec<Name>,
}

impl Layer for TableInspection {
    type Layer = ApplicationLayer;
}
