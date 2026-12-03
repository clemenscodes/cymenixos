mod error;

use std::process;

use plan_application::command::Command;
use plan_application::port::program_runner;
use plan_application::program_outcome::ProgramOutcome;

pub use error::Error;
use error::parts::ErrorParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct ProgramRunner;

impl From<()> for ProgramRunner {
    fn from((): ()) -> Self {
        Self
    }
}

impl program_runner::ProgramRunner for ProgramRunner {
    type Error = Error;

    fn try_complete_program(&self, command: &Command) -> Result<ProgramOutcome, Self::Error> {
        let program = command.program();
        let arguments = command.arguments();
        let mut process_command = process::Command::new(program);
        process_command.args(arguments);
        for variable in command.environment() {
            let name = variable.name();
            let value = variable.value();
            process_command.env(name, value);
        }
        let status = process_command.status().map_err(|source| {
            Error::from(ErrorParts {
                program: program.to_owned(),
                description: source.to_string(),
            })
        })?;
        if status.success() {
            return Ok(ProgramOutcome::Success);
        }
        let status_text = match status.code() {
            Some(code) => format!("exit {code}"),
            None => status.to_string(),
        };
        let outcome = ProgramOutcome::Error { status_text };
        Ok(outcome)
    }
}
