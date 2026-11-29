pub trait PlanRunner {
    type Error: core::error::Error;

    fn try_follow_plan(&self, path: &str) -> Result<(), Self::Error>;
}
