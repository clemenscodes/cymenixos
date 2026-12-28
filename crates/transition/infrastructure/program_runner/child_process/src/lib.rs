mod error;

use std::os::unix::process::CommandExt as _;
use std::process::Command;
use std::process::ExitStatus;
use std::process::Stdio;

use transition_application::machine_root::MachineRoot;
use transition_application::port::program_runner;
use transition_application::window_heading::HEADING_VARIABLE;
use transition_application::window_heading::STEP_VARIABLE;
use transition_application::window_heading::window_heading;

pub use error::Error;
use error::parts::ErrorParts;

const CONFINEMENT_PROGRAM: &str = "chroot";

fn status_description(status: ExitStatus) -> String {
    match status.code() {
        Some(code) => format!("exit {code}"),
        None => status.to_string(),
    }
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ProgramRunner {
    root: MachineRoot,
}

impl From<MachineRoot> for ProgramRunner {
    fn from(root: MachineRoot) -> Self {
        Self { root }
    }
}

impl ProgramRunner {
    fn compose_command(&self, path: &str, arguments: &[String]) -> Command {
        let mut command = match &self.root {
            MachineRoot::Running => Command::new(path),
            MachineRoot::Directory { path: root_path } => {
                let mut confinement = Command::new(CONFINEMENT_PROGRAM);
                confinement.arg(root_path).arg(path);
                confinement
            }
        };
        command.args(arguments);
        let heading = window_heading();
        if !heading.text.is_empty() {
            command.env(HEADING_VARIABLE, heading.text);
            command.env(STEP_VARIABLE, heading.step.to_string());
        }
        command
    }
}

impl program_runner::ProgramRunner for ProgramRunner {
    type Error = Error;

    fn try_complete_program(&self, path: &str, arguments: &[String]) -> Result<(), Self::Error> {
        let mut command = self.compose_command(path, arguments);
        let status = command.status().map_err(|source| {
            Error::from(ErrorParts {
                path: path.to_owned(),
                description: source.to_string(),
            })
        })?;
        if status.success() {
            return Ok(());
        }
        Err(Error::from(ErrorParts {
            path: path.to_owned(),
            description: status_description(status),
        }))
    }

    fn try_replace_program(&self, path: &str, arguments: &[String]) -> Self::Error {
        let mut command = self.compose_command(path, arguments);
        let source = command.exec();
        Error::from(ErrorParts {
            path: path.to_owned(),
            description: source.to_string(),
        })
    }

    fn try_read_program_output(
        &self,
        path: &str,
        arguments: &[String],
    ) -> Result<Vec<u8>, Self::Error> {
        let mut command = self.compose_command(path, arguments);
        command.stdin(Stdio::inherit()).stderr(Stdio::inherit());
        let output = command.output().map_err(|source| {
            Error::from(ErrorParts {
                path: path.to_owned(),
                description: source.to_string(),
            })
        })?;
        if output.status.success() {
            return Ok(output.stdout);
        }
        Err(Error::from(ErrorParts {
            path: path.to_owned(),
            description: status_description(output.status),
        }))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::ffi::OsStr;

    #[test]
    fn a_program_of_the_running_root_starts_as_it_is() {
        let root = MachineRoot::Running;
        let program_runner = ProgramRunner::from(root);
        let program_arguments = Vec::new();

        let command = program_runner.compose_command(
            "/nix/store/a-generation/flavors/desktop/boot",
            &program_arguments,
        );

        let arguments: Vec<&OsStr> = command.get_args().collect();
        let argument_expectation: Vec<&OsStr> = Vec::new();
        assert_eq!(
            command.get_program(),
            "/nix/store/a-generation/flavors/desktop/boot"
        );
        assert_eq!(arguments, argument_expectation);
    }

    #[test]
    fn a_program_below_a_root_starts_inside_that_root() {
        let root = MachineRoot::Directory {
            path: "/mnt".to_owned(),
        };
        let program_runner = ProgramRunner::from(root);
        let program_arguments = Vec::new();

        let command = program_runner.compose_command(
            "/nix/store/a-generation/flavors/desktop/boot",
            &program_arguments,
        );

        let arguments: Vec<_> = command.get_args().collect();
        assert_eq!(command.get_program(), "chroot");
        assert_eq!(
            arguments,
            vec!["/mnt", "/nix/store/a-generation/flavors/desktop/boot"]
        );
    }

    #[test]
    fn a_program_receives_its_arguments_after_its_path() {
        let root = MachineRoot::Directory {
            path: "/mnt".to_owned(),
        };
        let program_runner = ProgramRunner::from(root);
        let program_arguments = vec!["5".to_owned()];

        let command = program_runner.compose_command(
            "/nix/store/a-selection/bin/firmware-selection-eac",
            &program_arguments,
        );

        let arguments: Vec<_> = command.get_args().collect();
        assert_eq!(
            arguments,
            vec![
                "/mnt",
                "/nix/store/a-selection/bin/firmware-selection-eac",
                "5"
            ]
        );
    }
}
