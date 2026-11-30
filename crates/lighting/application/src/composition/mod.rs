use crate::port::configuration_source::ConfigurationSource;
use crate::port::lighting_server::LightingServer;
use crate::port::pause::Pause;
use crate::port::state_store::StateStore;

pub trait Composition {
    type ConfigurationSource: ConfigurationSource;
    type StateStore: StateStore;
    type LightingServer: LightingServer;
    type Pause: Pause;
}
