use domain_driven_design_application::layer::ApplicationLayer;
use domain_driven_design_application::layer::Layer;
use transition_core_storage_layer::layer_state::LayerState;

use crate::storage::declaration::container::Container;
use crate::storage::declaration::device_path::DevicePath;
use crate::storage::declaration::pool::Pool;
use crate::storage::declaration::serial::Serial;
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
