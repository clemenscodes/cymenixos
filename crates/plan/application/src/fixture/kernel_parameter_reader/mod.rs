use crate::fixture::error::FixtureError;
use crate::kernel_parameters::KernelParameters;
use crate::port::kernel_parameter_reader::KernelParameterReader;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct KernelParameterReaderFixture {
    command_line: String,
}

impl From<&str> for KernelParameterReaderFixture {
    fn from(command_line: &str) -> Self {
        let owned_command_line = command_line.to_owned();
        Self {
            command_line: owned_command_line,
        }
    }
}

impl KernelParameterReader for KernelParameterReaderFixture {
    type Error = FixtureError;

    fn try_read_kernel_parameters(&self) -> Result<KernelParameters, Self::Error> {
        let command_line = self.command_line.as_str();
        Ok(KernelParameters::from(command_line))
    }
}
