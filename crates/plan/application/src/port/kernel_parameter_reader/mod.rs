use crate::kernel_parameters::KernelParameters;

pub trait KernelParameterReader {
    type Error: core::error::Error;

    fn try_read_kernel_parameters(&self) -> Result<KernelParameters, Self::Error>;
}
