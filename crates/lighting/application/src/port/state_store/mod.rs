use lighting_core_lighting::lighting_state::LightingState;

pub trait StateStore {
    type Error: core::error::Error;

    fn try_read_state(&self) -> Result<LightingState, Self::Error>;

    fn try_write_state(&self, state: &LightingState) -> Result<(), Self::Error>;
}
