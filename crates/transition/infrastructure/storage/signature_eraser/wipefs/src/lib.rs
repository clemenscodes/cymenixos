mod error;

use std::process::Command;

use domain_driven_design_application::adapter::Adapter;
use domain_driven_design_application::layer::InfrastructureLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::port::DrivenPort;
use domain_driven_design_application::port::Port;
use transition_application::port::storage::signature_eraser;
use transition_application::storage::declaration::device_path::DevicePath;

pub use error::Error;

const WIPEFS_PROGRAM: &str = "wipefs";
const ERASURE_OPTIONS: [&str; 2] = ["--all", "--quiet"];

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct SignatureEraser;

impl From<()> for SignatureEraser {
    fn from((): ()) -> Self {
        Self
    }
}

impl Layer for SignatureEraser {
    type Layer = InfrastructureLayer;
}

impl Adapter for SignatureEraser {}

impl Port for SignatureEraser {}

impl DrivenPort for SignatureEraser {}

fn erasure_arguments(device: &DevicePath) -> Vec<&str> {
    let mut arguments = ERASURE_OPTIONS.to_vec();
    arguments.push(device.text());
    arguments
}

impl signature_eraser::SignatureEraser for SignatureEraser {
    type Error = Error;

    fn try_erase_signatures(&self, device: &DevicePath) -> Result<(), Self::Error> {
        let arguments = erasure_arguments(device);
        let mut words = vec![WIPEFS_PROGRAM];
        words.extend_from_slice(&arguments);
        let invocation = words.join(" ");
        let output = Command::new(WIPEFS_PROGRAM)
            .args(&arguments)
            .output()
            .map_err(|source| Error::Start {
                invocation: invocation.clone(),
                description: source.to_string(),
            })?;
        if output.status.success() {
            return Ok(());
        }
        let status = match output.status.code() {
            Some(code) => code.to_string(),
            None => output.status.to_string(),
        };
        let standard_error = String::from_utf8_lossy(&output.stderr).trim().to_owned();
        Err(Error::Status {
            invocation,
            status,
            standard_error,
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn every_signature_of_the_device_is_erased_quietly() {
        let device = DevicePath::from("/dev/vda2");

        let arguments = erasure_arguments(&device);

        assert_eq!(arguments, vec!["--all", "--quiet", "/dev/vda2"]);
    }
}
