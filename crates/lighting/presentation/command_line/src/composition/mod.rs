use lighting_application::composition;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct Composition;

impl composition::Composition for Composition {
    type ConfigurationSource = lighting_adapter_configuration_source_json_file::ConfigurationSource;
    type StateStore = lighting_adapter_state_store_json_file::StateStore;
    type LightingServer = lighting_adapter_lighting_server_openrgb_sdk::LightingServer;
    type Pause = lighting_adapter_pause_thread::Pause;
}
