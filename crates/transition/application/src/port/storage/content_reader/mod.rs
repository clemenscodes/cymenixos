use domain_driven_design_core::port::DrivenPort;
use transition_core_storage_declaration::device_path::DevicePath;
use transition_core_storage_loss::content::Content;
use transition_core_storage_loss::signature::Signature;

pub trait ContentReader: DrivenPort {
    type Error: core::error::Error;

    fn try_read_signature(&self, device: &DevicePath) -> Result<Signature, Self::Error>;

    fn try_read_contents(&self, disk: &DevicePath) -> Result<Vec<Content>, Self::Error>;
}
