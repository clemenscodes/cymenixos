use domain_driven_design_application::port::DrivenPort;

pub trait ClosureStore: DrivenPort {
    type Error: core::error::Error;

    fn try_read_absent_paths(
        &self,
        generation: &str,
        closure_directory: Option<&str>,
        root: &str,
    ) -> Result<Vec<String>, Self::Error>;

    fn try_register_closure(
        &self,
        generation: &str,
        closure_directory: Option<&str>,
        root: &str,
    ) -> Result<(), Self::Error>;
}
