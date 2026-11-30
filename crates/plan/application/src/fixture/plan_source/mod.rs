use plan_core_plan::plan::Plan;

use crate::fixture::error::FixtureError;
use crate::port::plan_source::PlanSource;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct PlanSourceFixture {
    plan: Plan,
}

impl From<Plan> for PlanSourceFixture {
    fn from(plan: Plan) -> Self {
        Self { plan }
    }
}

impl PlanSource for PlanSourceFixture {
    type Error = FixtureError;

    fn try_read_plan(&self) -> Result<Plan, Self::Error> {
        let plan = self.plan.clone();
        Ok(plan)
    }
}
