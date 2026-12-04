use domain_driven_design_core::layer::ApplicationLayer;
use domain_driven_design_core::layer::Layer;
use transition_core_storage_declaration::device_path::DevicePath;
use transition_core_storage_layer::layer_state::LayerState;

pub(crate) struct Unlocked {
    pub(crate) state: LayerState,
    pub(crate) devices: Vec<DevicePath>,
}

impl Layer for Unlocked {
    type Layer = ApplicationLayer;
}
