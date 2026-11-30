use crate::composition;
use crate::fixture::configuration_source::ConfigurationSource;
use crate::fixture::lighting_server::LightingServer;
use crate::fixture::pause::Pause;
use crate::fixture::state_store::StateStore;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct Composition;

impl composition::Composition for Composition {
    type ConfigurationSource = ConfigurationSource;
    type StateStore = StateStore;
    type LightingServer = LightingServer;
    type Pause = Pause;
}
