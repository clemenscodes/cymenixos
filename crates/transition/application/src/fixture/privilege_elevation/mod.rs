use core::cell::RefCell;

use crate::fixture::error::FixtureError;
use crate::port::privilege_elevation::ElevatedTransition;
use crate::port::privilege_elevation::PrivilegeElevation;
use crate::port::privilege_elevation::TransitionStatus;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub struct PrivilegeElevationFixture {
    status: TransitionStatus,
    transitions: RefCell<Vec<ElevatedTransition>>,
}

impl From<TransitionStatus> for PrivilegeElevationFixture {
    fn from(status: TransitionStatus) -> Self {
        Self {
            status,
            transitions: RefCell::default(),
        }
    }
}

impl Default for PrivilegeElevationFixture {
    fn default() -> Self {
        Self::from(TransitionStatus::Success)
    }
}

impl PrivilegeElevationFixture {
    pub fn transitions(&self) -> Vec<ElevatedTransition> {
        self.transitions.borrow().clone()
    }
}

impl PrivilegeElevation for PrivilegeElevationFixture {
    type Error = FixtureError;

    fn try_elevate_transition(
        &self,
        transition: &ElevatedTransition,
    ) -> Result<TransitionStatus, Self::Error> {
        self.transitions.borrow_mut().push(transition.clone());
        Ok(self.status)
    }
}
