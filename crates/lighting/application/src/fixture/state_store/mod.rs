use std::cell::RefCell;

use lighting_core_lighting::lighting_state::LightingState;

use crate::fixture::error::Error;
use crate::port::state_store;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub struct StateStore {
    pub state: RefCell<LightingState>,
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
