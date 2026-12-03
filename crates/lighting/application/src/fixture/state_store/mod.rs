use std::cell::RefCell;

use lighting_core_lighting::lighting_state::LightingState;

use crate::fixture::error::Error;
use crate::port::state_store;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub struct StateStore {
    state: RefCell<LightingState>,
}

impl From<LightingState> for StateStore {
    fn from(lighting_state: LightingState) -> Self {
        let state = RefCell::new(lighting_state);
        Self { state }
    }
}

impl state_store::StateStore for StateStore {
    type Error = Error;

    fn try_read_state(&self) -> Result<LightingState, Self::Error> {
        Ok(*self.state.borrow())
    }

    fn try_write_state(&self, state: &LightingState) -> Result<(), Self::Error> {
        self.state.replace(*state);
        Ok(())
    }
}
