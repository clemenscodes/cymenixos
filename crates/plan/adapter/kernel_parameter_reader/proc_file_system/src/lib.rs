mod error;

use std::fs;
use std::path::PathBuf;

use plan_application::kernel_parameters::KernelParameters;
use plan_application::port::kernel_parameter_reader;

pub use error::Error;
use error::parts::ErrorParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct KernelParameterReader {
    command_line_path: PathBuf,
}

impl From<()> for KernelParameterReader {
    fn from((): ()) -> Self {
        let command_line_path = PathBuf::from("/proc/cmdline");
        Self { command_line_path }
    }
}

impl kernel_parameter_reader::KernelParameterReader for KernelParameterReader {
    type Error = Error;

    fn try_read_kernel_parameters(&self) -> Result<KernelParameters, Self::Error> {
        let path = &self.command_line_path;
        let command_line = fs::read_to_string(path).map_err(|source| {
            Error::from(ErrorParts {
                path: path.display().to_string(),
                description: source.to_string(),
            })
        })?;
        let command_line_text = command_line.as_str();
        Ok(KernelParameters::from(command_line_text))
    }
}
