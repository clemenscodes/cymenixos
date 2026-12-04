use domain_driven_design_core::port::DrivenPort;

pub trait ClosureStore: DrivenPort {
    type Error: core::error::Error;

    fn try_copy_closure(
        &self,
        generation: &str,
        closure_directory: Option<&str>,
        root: &str,
    ) -> Result<u64, Self::Error>;
}
