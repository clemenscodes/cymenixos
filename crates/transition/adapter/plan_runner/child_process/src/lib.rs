mod error;

use std::process::Command;

use transition_application::machine_root::MachineRoot;
use transition_application::port::plan_runner;

pub use error::Error;
use error::parts::ErrorParts;

const CONFINEMENT_PROGRAM: &str = "chroot";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct PlanRunner {
    root: MachineRoot,
}

impl From<MachineRoot> for PlanRunner {
    fn from(root: MachineRoot) -> Self {
        Self { root }
    }
}

impl PlanRunner {
    fn compose_command(&self, path: &str) -> Command {
        match &self.root {
            MachineRoot::Running => Command::new(path),
            MachineRoot::Directory { path: root_path } => {
                let mut command = Command::new(CONFINEMENT_PROGRAM);
                command.arg(root_path).arg(path);
                command
            }
        }
    }
}

impl plan_runner::PlanRunner for PlanRunner {
    type Error = Error;

    fn try_follow_plan(&self, path: &str) -> Result<(), Self::Error> {
        let mut command = self.compose_command(path);
        let status = command.status().map_err(|source| {
            Error::from(ErrorParts {
                path: path.to_owned(),
                description: source.to_string(),
            })
        })?;
        if status.success() {
            return Ok(());
        }
        let description = match status.code() {
            Some(code) => format!("exit {code}"),
            None => status.to_string(),
        };
        Err(Error::from(ErrorParts {
            path: path.to_owned(),
            description,
        }))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::ffi::OsStr;

    #[test]
    fn a_plan_of_the_running_root_is_its_own_program() {
        let root = MachineRoot::Running;
        let plan_runner = PlanRunner::from(root);

        let command = plan_runner.compose_command("/nix/store/a-generation/flavors/desktop/boot");

        let arguments: Vec<&OsStr> = command.get_args().collect();
        let argument_expectation: Vec<&OsStr> = Vec::new();
        assert_eq!(
            command.get_program(),
            "/nix/store/a-generation/flavors/desktop/boot"
        );
        assert_eq!(arguments, argument_expectation);
    }

    #[test]
    fn a_plan_below_a_root_runs_inside_that_root() {
        let root = MachineRoot::Directory {
            path: "/mnt".to_owned(),
        };
        let plan_runner = PlanRunner::from(root);

        let command = plan_runner.compose_command("/nix/store/a-generation/flavors/desktop/boot");

        let arguments: Vec<_> = command.get_args().collect();
        assert_eq!(command.get_program(), "chroot");
        assert_eq!(
            arguments,
            vec!["/mnt", "/nix/store/a-generation/flavors/desktop/boot"]
        );
    }
}
