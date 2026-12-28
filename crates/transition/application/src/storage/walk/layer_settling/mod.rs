use domain_driven_design_application::layer::ApplicationLayer;
use domain_driven_design_application::layer::Layer;
use transition_core_storage_layer::growth_mode::GrowthMode;
use transition_core_storage_layer::layer_state::LayerState;

use crate::storage::declaration::device_path::DevicePath;
use crate::storage::declaration::serial::Serial;
use crate::storage::declaration::tools::Tools;
use crate::storage::walk::layer_kind::LayerKind;

pub(crate) struct LayerSettling<'tools> {
    pub(crate) subject: String,
    pub(crate) serial: Serial,
    pub(crate) parent: LayerState,
    pub(crate) tools: &'tools Tools,
    pub(crate) devices: Vec<DevicePath>,
    pub(crate) growth_mode: GrowthMode,
    pub(crate) kind: LayerKind,
}

impl Layer for LayerSettling<'_> {
    type Layer = ApplicationLayer;
}
