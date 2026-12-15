pub trait ProgramRunner {
    type Error: core::error::Error;

    fn try_complete_program(&self, path: &str, arguments: &[String]) -> Result<(), Self::Error>;

    fn try_replace_program(&self, path: &str, arguments: &[String]) -> Self::Error;

    fn try_read_program_output(
        &self,
        path: &str,
        arguments: &[String],
    ) -> Result<Vec<u8>, Self::Error>;
}
