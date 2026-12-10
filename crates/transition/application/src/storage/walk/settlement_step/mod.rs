use domain_driven_design_core::layer::ApplicationLayer;
use domain_driven_design_core::layer::Layer;
use transition_core_storage_declaration::device_path::DevicePath;
use transition_core_storage_declaration::file_system::FileSystem;
use transition_core_storage_declaration::pool::Pool;
use transition_core_storage_declaration::serial::Serial;
use transition_core_storage_declaration::volume::Volume;
use transition_core_storage_layer::layer_state::LayerState;

use crate::storage::walk::container_owner::ContainerOwner;
use crate::storage::walk::container_settling::ContainerSettling;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub(crate) enum SettlementStep<'declaration> {
    Container {
        settling: ContainerSettling<'declaration>,
    },
    Volume {
        pool: &'declaration Pool,
        place: String,
        serial: Serial,
        parent: LayerState,
        volume: &'declaration Volume,
    },
    FileSystem {
        pool: &'declaration Pool,
        owner: ContainerOwner,
        place: String,
        parent: LayerState,
        devices: Vec<DevicePath>,
        file_system: &'declaration FileSystem,
    },
}

impl Layer for SettlementStep<'_> {
    type Layer = ApplicationLayer;
}
