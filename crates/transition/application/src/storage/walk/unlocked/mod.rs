use domain_driven_design_application::layer::ApplicationLayer;
use domain_driven_design_application::layer::Layer;
use transition_core_storage_layer::layer_state::LayerState;

use crate::storage::declaration::device_path::DevicePath;

pub(crate) struct Unlocked {
    pub(crate) state: LayerState,
    pub(crate) devices: Vec<DevicePath>,
}

impl Layer for Unlocked {
    type Layer = ApplicationLayer;
}
