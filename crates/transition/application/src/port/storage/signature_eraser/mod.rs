use domain_driven_design_core::port::DrivenPort;
use transition_core_storage_declaration::device_path::DevicePath;

pub trait SignatureEraser: DrivenPort {
    type Error: core::error::Error;

    fn try_erase_signatures(&self, device: &DevicePath) -> Result<(), Self::Error>;
}
