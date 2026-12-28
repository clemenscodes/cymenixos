use domain_driven_design_application::port::DrivenPort;

use crate::storage::declaration::device_path::DevicePath;

pub trait SignatureEraser: DrivenPort {
    type Error: core::error::Error;

    fn try_erase_signatures(&self, device: &DevicePath) -> Result<(), Self::Error>;
}
