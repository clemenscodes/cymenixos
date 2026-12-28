mod error;

use std::process::Command;

use domain_driven_design_application::adapter::Adapter;
use domain_driven_design_application::layer::InfrastructureLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::port::DrivenPort;
use domain_driven_design_application::port::Port;
use transition_application::port::storage::closure_supply;

pub use error::Error;
use error::parts::ErrorParts;

const COPY_PROGRAM: &str = "cp";
const STORE_DIRECTORY: &str = "nix/store";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct ClosureSupply;

impl From<()> for ClosureSupply {
    fn from((): ()) -> Self {
        Self
    }
}

impl Layer for ClosureSupply {
    type Layer = InfrastructureLayer;
}

impl Adapter for ClosureSupply {}

impl Port for ClosureSupply {}

impl DrivenPort for ClosureSupply {}

fn copy_arguments(paths: &[String], root: &str) -> Vec<String> {
    let mut arguments = vec!["--archive".to_owned()];
    arguments.extend(paths.iter().cloned());
    arguments.push(format!("{root}/{STORE_DIRECTORY}/"));
    arguments
}

impl closure_supply::ClosureSupply for ClosureSupply {
    type Error = Error;

    fn try_supply_paths(&self, paths: &[String], root: &str) -> Result<(), Self::Error> {
        let arguments = copy_arguments(paths, root);
        let invocation = format!("{COPY_PROGRAM} --archive … {root}/{STORE_DIRECTORY}/");
        let output = Command::new(COPY_PROGRAM)
            .args(&arguments)
            .output()
            .map_err(|error| {
                Error::from(ErrorParts {
                    invocation: invocation.clone(),
                    description: error.to_string(),
                })
            })?;
        if !output.status.success() {
            let standard_error = String::from_utf8_lossy(&output.stderr).trim().to_owned();
            return Err(Error::from(ErrorParts {
                invocation,
                description: format!("{}: {standard_error}", output.status),
            }));
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_absent_paths_are_copied_with_their_attributes_into_the_store_of_the_root() {
        let paths = vec!["/nix/store/a-first".to_owned()];

        let arguments = copy_arguments(&paths, "/mnt");

        assert_eq!(
            arguments,
            vec!["--archive", "/nix/store/a-first", "/mnt/nix/store/"]
        );
    }
}
