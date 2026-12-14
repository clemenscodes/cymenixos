use core::cell::RefCell;

use crate::fixture::error::FixtureError;
use crate::port::privilege_elevation::ElevatedSelection;
use crate::port::privilege_elevation::ElevatedTransition;
use crate::port::privilege_elevation::Privilege;
use crate::port::privilege_elevation::PrivilegeElevation;
use crate::port::privilege_elevation::TransitionStatus;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub struct PrivilegeElevationFixture {
    status: TransitionStatus,
    privilege: Privilege,
    transitions: RefCell<Vec<ElevatedTransition>>,
    selections: RefCell<Vec<ElevatedSelection>>,
}

impl From<TransitionStatus> for PrivilegeElevationFixture {
    fn from(status: TransitionStatus) -> Self {
        Self {
            status,
            privilege: Privilege::Account,
            transitions: RefCell::default(),
            selections: RefCell::default(),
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

    pub fn selections(&self) -> Vec<ElevatedSelection> {
        self.selections.borrow().clone()
    }

    pub fn insert_privilege(&mut self, privilege: Privilege) {
        self.privilege = privilege;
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

    fn try_elevate_selection(
        &self,
        selection: &ElevatedSelection,
    ) -> Result<TransitionStatus, Self::Error> {
        self.selections.borrow_mut().push(selection.clone());
        Ok(self.status)
    }

    fn try_read_privilege(&self) -> Result<Privilege, Self::Error> {
        Ok(self.privilege)
    }
}
