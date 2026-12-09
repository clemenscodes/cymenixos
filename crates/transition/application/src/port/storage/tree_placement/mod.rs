use domain_driven_design_core::port::DrivenPort;

pub trait TreePlacement: DrivenPort {
    type Error: core::error::Error;

    fn try_place_tree(&self, source: &str, target: &str) -> Result<(), Self::Error>;

    fn try_place_secret(&self, source: &str, target: &str) -> Result<(), Self::Error>;

    fn try_copy_tree(&self, source: &str, target: &str) -> Result<(), Self::Error>;
}
