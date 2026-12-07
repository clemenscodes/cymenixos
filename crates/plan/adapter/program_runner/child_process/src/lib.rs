mod error;
pub mod kernel_log_relay;
pub mod parts;

use std::ffi::OsStr;
use std::io;
use std::io::PipeReader;
use std::path::Path;
use std::process;
use std::process::Child;
use std::process::ExitStatus;
use std::process::Stdio;
use std::sync::Mutex;
use std::thread;
use std::time::Duration;
use std::time::Instant;

use plan_application::command::Command;
use plan_application::port::program_runner;
use plan_application::program_outcome::ProgramOutcome;

pub use error::Error;
use error::parts::ErrorParts;
use parts::ProgramRunnerParts;

const KERNEL_LOG_PATH: &str = "/dev/kmsg";
const INIT_PROCESS: u32 = 1;
const RELAY_BOUND: Duration = Duration::from_millis(200);
const RELAY_INTERVAL: Duration = Duration::from_millis(1);

#[derive(Debug)]
pub struct ProgramRunner {
    relay_request: String,
    lingering_relays: Mutex<Vec<Child>>,
}

impl From<ProgramRunnerParts> for ProgramRunner {
    fn from(parts: ProgramRunnerParts) -> Self {
        let ProgramRunnerParts { relay_request } = parts;
        let lingering_relays = Mutex::new(Vec::new());
        Self {
            relay_request,
            lingering_relays,
        }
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

fn program_name(program: &str) -> &OsStr {
    let path = Path::new(program);
    match path.file_name() {
        Some(file_name) => file_name,
        None => path.as_os_str(),
    }
}

fn try_check_relay_status(program: &str, status: ExitStatus) -> Result<(), Error> {
    if status.success() {
        return Ok(());
    }
    let description =
        format!("the relay of its output into the log of the kernel ended with {status}");
    Err(runner_error(program, &description))
}

fn try_reap_lingering_relays(program: &str, relays: &mut Vec<Child>) -> Result<(), Error> {
    let mut running_relays = Vec::new();
    for mut relay in relays.drain(..) {
        match relay.try_wait() {
            Ok(Some(status)) => try_check_relay_status(program, status)?,
            Ok(None) => running_relays.push(relay),
            Err(source) => return Err(runner_error(program, &source)),
        }
    }
    *relays = running_relays;
    Ok(())
}

impl ProgramRunner {
    fn try_start_relay(&self, program: &str, reader: PipeReader) -> Result<Child, Error> {
        let Some(relay_program) = std::env::args_os().next() else {
            let description = "the command line names no program of its own to relay the output";
            return Err(runner_error(program, &description));
        };
        let relay_input = Stdio::from(reader);
        let name = program_name(program);
        process::Command::new(relay_program)
            .arg(&self.relay_request)
            .arg(name)
            .stdin(relay_input)
            .spawn()
            .map_err(|source| runner_error(program, &source))
    }

    fn try_keep_relay(&self, program: &str, relay: Child) -> Result<(), Error> {
        let mut relays = self
            .lingering_relays
            .lock()
            .map_err(|source| runner_error(program, &source))?;
        try_reap_lingering_relays(program, &mut relays)?;
        relays.push(relay);
        Ok(())
    }

    fn try_settle_relay(&self, program: &str, mut relay: Child) -> Result<(), Error> {
        let deadline = Instant::now() + RELAY_BOUND;
        loop {
            match relay.try_wait() {
                Ok(Some(status)) => return try_check_relay_status(program, status),
                Ok(None) if Instant::now() < deadline => thread::sleep(RELAY_INTERVAL),
                Ok(None) => return self.try_keep_relay(program, relay),
                Err(source) => return Err(runner_error(program, &source)),
            }
        }
    }

    fn try_complete_relayed_program(
        &self,
        program: &str,
        mut process_command: process::Command,
    ) -> Result<ExitStatus, Error> {
        let (reader, writer) = io::pipe().map_err(|source| runner_error(program, &source))?;
        let error_writer = writer
            .try_clone()
            .map_err(|source| runner_error(program, &source))?;
        let relay = self.try_start_relay(program, reader)?;
        let output = Stdio::from(writer);
        let error_output = Stdio::from(error_writer);
        process_command.stdout(output);
        process_command.stderr(error_output);
        let spawn_outcome = process_command.spawn();
        drop(process_command);
        let status_outcome = match spawn_outcome {
            Ok(mut child) => child.wait(),
            Err(source) => Err(source),
        };
        self.try_settle_relay(program, relay)?;
        status_outcome.map_err(|source| runner_error(program, &source))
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
        let status = if kernel_log_presence() {
            self.try_complete_relayed_program(program, process_command)?
        } else {
            process_command
                .status()
                .map_err(|source| runner_error(program, &source))?
        };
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
