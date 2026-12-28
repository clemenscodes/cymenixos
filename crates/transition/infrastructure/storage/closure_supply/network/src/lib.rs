mod error;

use std::process::Command;
use std::process::Stdio;

use domain_driven_design_application::adapter::Adapter;
use domain_driven_design_application::layer::InfrastructureLayer;
use domain_driven_design_application::layer::Layer;
use domain_driven_design_application::port::DrivenPort;
use domain_driven_design_application::port::Port;
use transition_application::port::storage::closure_supply;

pub use error::Error;
use error::parts::ErrorParts;

const NIX_PROGRAM: &str = "nix";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ClosureSupply {
    derivation: String,
}

impl From<String> for ClosureSupply {
    fn from(derivation: String) -> Self {
        Self { derivation }
    }
}

impl Layer for ClosureSupply {
    type Layer = InfrastructureLayer;
}

impl Adapter for ClosureSupply {}

impl Port for ClosureSupply {}

impl DrivenPort for ClosureSupply {}

fn realisation_arguments(derivation: &str, root: &str) -> Vec<String> {
    vec![
        "--extra-experimental-features".to_owned(),
        "nix-command".to_owned(),
        "build".to_owned(),
        "--no-link".to_owned(),
        "--print-build-logs".to_owned(),
        "--eval-store".to_owned(),
        "auto".to_owned(),
        "--store".to_owned(),
        root.to_owned(),
        format!("{derivation}^*"),
    ]
}

impl closure_supply::ClosureSupply for ClosureSupply {
    type Error = Error;

    fn try_supply_paths(&self, _: &[String], root: &str) -> Result<(), Self::Error> {
        let arguments = realisation_arguments(&self.derivation, root);
        let invocation = format!("{NIX_PROGRAM} {}", arguments.join(" "));
        let status = Command::new(NIX_PROGRAM)
            .args(&arguments)
            .stdout(Stdio::inherit())
            .stderr(Stdio::inherit())
            .status()
            .map_err(|error| {
                Error::from(ErrorParts {
                    invocation: invocation.clone(),
                    description: error.to_string(),
                })
            })?;
        if !status.success() {
            return Err(Error::from(ErrorParts {
                invocation,
                description: status.to_string(),
            }));
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_derivation_of_the_generation_is_copied_from_the_running_store_and_built_in_the_root() {
        let derivation = "/nix/store/a-generation.drv";

        let arguments = realisation_arguments(derivation, "/mnt");

        assert_eq!(
            arguments,
            vec![
                "--extra-experimental-features",
                "nix-command",
                "build",
                "--no-link",
                "--print-build-logs",
                "--eval-store",
                "auto",
                "--store",
                "/mnt",
                "/nix/store/a-generation.drv^*"
            ]
        );
    }
}
