use domain_driven_design_application::layer::ApplicationLayer;
use domain_driven_design_application::layer::Layer;
use transition_core_storage_layer::layer_state::LayerState;

use crate::storage::declaration::device_path::DevicePath;
use crate::storage::declaration::file_system::FileSystem;
use crate::storage::declaration::pool::Pool;
use crate::storage::declaration::serial::Serial;
use crate::storage::declaration::volume::Volume;
use crate::storage::walk::container_owner::ContainerOwner;
use crate::storage::walk::container_settling::ContainerSettling;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub(crate) enum SettlementTask<'declaration> {
    Container {
        settling: ContainerSettling<'declaration>,
    },
    Volume {
        pool: &'declaration Pool,
        location: String,
        serial: Serial,
        parent: LayerState,
        volume: &'declaration Volume,
    },
    FileSystem {
        pool: &'declaration Pool,
        owner: ContainerOwner,
        location: String,
        parent: LayerState,
        devices: Vec<DevicePath>,
        file_system: &'declaration FileSystem,
    },
}

impl Layer for SettlementTask<'_> {
    type Layer = ApplicationLayer;
}
