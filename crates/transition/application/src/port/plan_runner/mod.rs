pub trait PlanRunner {
    type Error: core::error::Error;

    fn try_follow_plan(&self, path: &str, arguments: &[String]) -> Result<(), Self::Error>;
}
