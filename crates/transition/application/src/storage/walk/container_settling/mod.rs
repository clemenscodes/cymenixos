use domain_driven_design_core::layer::ApplicationLayer;
use domain_driven_design_core::layer::Layer;
use transition_core_storage_declaration::container::Container;
use transition_core_storage_declaration::device_path::DevicePath;
use transition_core_storage_declaration::pool::Pool;
use transition_core_storage_declaration::serial::Serial;
use transition_core_storage_layer::layer_state::LayerState;

use crate::storage::walk::container_owner::ContainerOwner;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub(crate) struct ContainerSettling<'declaration> {
    pub(crate) pool: &'declaration Pool,
    pub(crate) owner: ContainerOwner,
    pub(crate) location: String,
    pub(crate) serial: Serial,
    pub(crate) parent: LayerState,
    pub(crate) devices: Vec<DevicePath>,
    pub(crate) container: &'declaration Container,
}

impl Layer for ContainerSettling<'_> {
    type Layer = ApplicationLayer;
}
