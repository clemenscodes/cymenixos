mod error;

use std::fs::File;
use std::fs::OpenOptions;
use std::path::Path;
use std::process;
use std::process::Stdio;

use plan_application::command::Command;
use plan_application::port::program_runner;
use plan_application::program_outcome::ProgramOutcome;

pub use error::Error;
use error::parts::ErrorParts;

const KERNEL_LOG_PATH: &str = "/dev/kmsg";
const INIT_PROCESS: u32 = 1;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct ProgramRunner;

impl From<()> for ProgramRunner {
    fn from((): ()) -> Self {
        Self
    }
}

fn runner_error(program: &str, description: &impl ToString) -> Error {
    let description = description.to_string();
    Error::from(ErrorParts {
        program: program.to_owned(),
        description,
    })
}

fn kernel_log_presence() -> bool {
    let process_identifier = process::id();
    let kernel_log = Path::new(KERNEL_LOG_PATH);
    process_identifier == INIT_PROCESS && kernel_log.exists()
}

fn try_open_kernel_log(program: &str) -> Result<File, Error> {
    OpenOptions::new()
        .write(true)
        .open(KERNEL_LOG_PATH)
        .map_err(|source| runner_error(program, &source))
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
        if kernel_log_presence() {
            let output = try_open_kernel_log(program)?;
            let error_output = try_open_kernel_log(program)?;
            process_command.stdout(Stdio::from(output));
            process_command.stderr(Stdio::from(error_output));
        }
        let status = process_command
            .status()
            .map_err(|source| runner_error(program, &source))?;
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
