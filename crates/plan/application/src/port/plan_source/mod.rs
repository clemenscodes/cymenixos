use plan_core_plan::plan::Plan;

pub trait PlanSource {
    type Error: core::error::Error;

    fn try_read_plan(&self) -> Result<Plan, Self::Error>;
}
