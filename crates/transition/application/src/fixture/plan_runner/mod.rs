use core::cell::RefCell;

use crate::fixture::error::FixtureError;
use crate::port::plan_runner::PlanRunner;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct PlanRunnerFixture {
    plans: RefCell<Vec<String>>,
}

impl PlanRunnerFixture {
    pub fn plans(&self) -> Vec<String> {
        self.plans.borrow().clone()
    }
}

impl PlanRunner for PlanRunnerFixture {
    type Error = FixtureError;

    fn try_follow_plan(&self, path: &str) -> Result<(), Self::Error> {
        let plan = path.to_owned();
        self.plans.borrow_mut().push(plan);
        Ok(())
    }
}
