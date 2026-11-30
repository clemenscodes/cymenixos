use core::cell::RefCell;
use core::convert::Infallible;

use wrapper_core_handoff::invocation::Invocation;

use crate::fixture::error::FixtureError;
use crate::port::process_replacement::ProcessReplacement;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct ProcessReplacementFixture {
    invocations: RefCell<Vec<Invocation>>,
}

impl ProcessReplacementFixture {
    pub fn invocations(&self) -> Vec<Invocation> {
        self.invocations.borrow().clone()
    }
}

impl ProcessReplacement for ProcessReplacementFixture {
    type Error = FixtureError;

    fn try_replace_process(&self, invocation: &Invocation) -> Result<Infallible, Self::Error> {
        let started_invocation = invocation.clone();
        self.invocations.borrow_mut().push(started_invocation);
        let description = "the fixture replaces no process";
        Err(FixtureError::from(description))
    }
}
