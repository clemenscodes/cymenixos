use domain_driven_design_application::port::DrivenPort;

pub trait ClosureSupply: DrivenPort {
    type Error: core::error::Error;

    fn try_supply_paths(&self, paths: &[String], root: &str) -> Result<(), Self::Error>;
}
