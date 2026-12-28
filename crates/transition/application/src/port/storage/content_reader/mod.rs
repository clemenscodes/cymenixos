use domain_driven_design_application::port::DrivenPort;

use crate::storage::declaration::device_path::DevicePath;
use crate::storage::loss::content::Content;
use crate::storage::loss::signature::Signature;

pub trait ContentReader: DrivenPort {
    type Error: core::error::Error;

    fn try_read_signature(&self, device: &DevicePath) -> Result<Signature, Self::Error>;

    fn try_read_contents(&self, disk: &DevicePath) -> Result<Vec<Content>, Self::Error>;
}
