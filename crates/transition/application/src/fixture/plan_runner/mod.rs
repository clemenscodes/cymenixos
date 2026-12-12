use core::cell::RefCell;

use crate::fixture::error::FixtureError;
use crate::port::plan_runner::PlanRunner;

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord, Default)]
pub struct PlanRunnerFixture {
    plans: RefCell<Vec<String>>,
    failing_plan_names: RefCell<Vec<String>>,
}

impl PlanRunnerFixture {
    pub fn plans(&self) -> Vec<String> {
        self.plans.borrow().clone()
    }

    pub fn insert_failing_plan_name(&self, plan_name: &str) {
        let owned_plan_name = plan_name.to_owned();
        self.failing_plan_names.borrow_mut().push(owned_plan_name);
    }

    pub fn clear_failing_plan_names(&self) {
        self.failing_plan_names.borrow_mut().clear();
    }
}

impl PlanRunner for PlanRunnerFixture {
    type Error = FixtureError;

    fn try_follow_plan(&self, path: &str, arguments: &[String]) -> Result<(), Self::Error> {
        let mut words = vec![path.to_owned()];
        words.extend_from_slice(arguments);
        let plan = words.join(" ");
        self.plans.borrow_mut().push(plan);
        let failing_plan_names = self.failing_plan_names.borrow();
        let failure_presence = failing_plan_names
            .iter()
            .any(|plan_name| path.ends_with(&format!("/{plan_name}")));
        if failure_presence {
            let description = format!("{path} failed");
            return Err(FixtureError::from(description));
        }
        Ok(())
    }
}
