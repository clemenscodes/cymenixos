use core::cell::RefCell;

use wrapper_core_handoff::capability_set::CapabilitySet;

use crate::fixture::error::FixtureError;
use crate::port::capability_controller::CapabilityController;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub struct CapabilityControllerFixture {
    permitted: CapabilitySet,
    raised: RefCell<Vec<CapabilitySet>>,
}

impl From<CapabilitySet> for CapabilityControllerFixture {
    fn from(permitted: CapabilitySet) -> Self {
        Self {
            permitted,
            raised: RefCell::default(),
        }
    }
}

impl CapabilityControllerFixture {
    pub fn raised(&self) -> Vec<CapabilitySet> {
        self.raised.borrow().clone()
    }
}

impl CapabilityController for CapabilityControllerFixture {
    type Error = FixtureError;

    fn try_read_permitted_capabilities(&self) -> Result<CapabilitySet, Self::Error> {
        Ok(self.permitted)
    }

    fn try_raise_capabilities(&self, capabilities: &CapabilitySet) -> Result<(), Self::Error> {
        let raised_capabilities = *capabilities;
        self.raised.borrow_mut().push(raised_capabilities);
        Ok(())
    }
}
