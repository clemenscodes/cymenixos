use crate::composition::Composition;

pub struct LightingParts<C: Composition> {
    pub configuration_source: C::ConfigurationSource,
    pub state_store: C::StateStore,
    pub server: C::LightingServer,
    pub pause: C::Pause,
}
