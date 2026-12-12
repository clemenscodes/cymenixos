mod error;
pub mod kernel_log_relay;
pub mod parts;

use std::ffi::OsStr;
use std::fs::OpenOptions;
use std::io;
use std::io::PipeReader;
use std::io::Write as _;
use std::path::Path;
use std::process;
use std::process::Child;
use std::process::ExitStatus;
use std::process::Stdio;
use std::sync::Mutex;
use std::sync::MutexGuard;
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

fn relay_status_errors(program: &str, status: ExitStatus) -> Vec<Error> {
    if status.success() {
        return Vec::new();
    }
    let description =
        format!("the relay of its output into the log of the kernel ended with {status}");
    vec![runner_error(program, &description)]
}

fn reap_relays(program: &str, relays: &mut Vec<Child>) -> Vec<Error> {
    let mut errors = Vec::new();
    let mut running_relays = Vec::new();
    for mut relay in relays.drain(..) {
        match relay.try_wait() {
            Ok(Some(status)) => errors.extend(relay_status_errors(program, status)),
            Ok(None) => running_relays.push(relay),
            Err(source) => errors.push(runner_error(program, &source)),
        }
    }
    *relays = running_relays;
    errors
}

fn report_relay_errors(errors: &[Error]) {
    for error in errors {
        let line = format!("error: cymenixos plan: {error}");
        let record = format!("<3>{line}\n");
        let kernel_log_writing = OpenOptions::new()
            .write(true)
            .open(KERNEL_LOG_PATH)
            .and_then(|mut kernel_log| kernel_log.write_all(record.as_bytes()));
        if let Err(source) = kernel_log_writing {
            writeln!(io::stderr(), "{line} ({KERNEL_LOG_PATH}: {source})").ok();
        }
    }
}

fn program_outcome(status: ExitStatus) -> ProgramOutcome {
    if status.success() {
        return ProgramOutcome::Success;
    }
    let status_text = match status.code() {
        Some(code) => format!("exit {code}"),
        None => status.to_string(),
    };
    ProgramOutcome::Error { status_text }
}

impl ProgramRunner {
    fn lingering_relays(&self) -> MutexGuard<'_, Vec<Child>> {
        match self.lingering_relays.lock() {
            Ok(relays) => relays,
            Err(poison) => poison.into_inner(),
        }
    }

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

    fn settle_relay(&self, program: &str, mut relay: Child) -> Vec<Error> {
        let deadline = Instant::now() + RELAY_BOUND;
        loop {
            match relay.try_wait() {
                Ok(Some(status)) => return relay_status_errors(program, status),
                Ok(None) if Instant::now() < deadline => thread::sleep(RELAY_INTERVAL),
                Ok(None) => {
                    self.lingering_relays().push(relay);
                    return Vec::new();
                }
                Err(source) => return vec![runner_error(program, &source)],
            }
        }
    }

    fn try_complete_relayed_program(
        &self,
        program: &str,
        mut process_command: process::Command,
    ) -> Result<ExitStatus, Error> {
        let reaping_errors = reap_relays(program, &mut self.lingering_relays());
        report_relay_errors(&reaping_errors);
        let (reader, writer) = io::pipe().map_err(|source| runner_error(program, &source))?;
        let error_writer = writer
            .try_clone()
            .map_err(|source| runner_error(program, &source))?;
        let relay = match self.try_start_relay(program, reader) {
            Ok(relay) => relay,
            Err(error) => {
                report_relay_errors(&[error]);
                return process_command
                    .status()
                    .map_err(|source| runner_error(program, &source));
            }
        };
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
        let settling_errors = self.settle_relay(program, relay);
        report_relay_errors(&settling_errors);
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
        Ok(program_outcome(status))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn runner() -> ProgramRunner {
        let relay_request = "kernel-log".to_owned();
        ProgramRunner::from(ProgramRunnerParts { relay_request })
    }

    fn try_spawn_shell(script: &str) -> Result<Child, io::Error> {
        process::Command::new("sh").arg("-c").arg(script).spawn()
    }

    #[test]
    fn a_relay_that_fails_yields_its_error_apart_from_the_status_of_its_program()
    -> Result<(), io::Error> {
        let runner = runner();
        let relay = try_spawn_shell("exit 3")?;

        let errors = runner.settle_relay("/bin/mount", relay);

        let descriptions: Vec<String> = errors.iter().map(Error::to_string).collect();
        assert_eq!(
            descriptions,
            vec![
                "/bin/mount: the relay of its output into the log of the kernel ended with exit status: 3"
            ]
        );
        assert!(runner.lingering_relays().is_empty());
        Ok(())
    }

    #[test]
    fn a_relay_that_outlives_its_bound_lingers_until_a_later_program_reaps_it()
    -> Result<(), io::Error> {
        let runner = runner();
        let relay = try_spawn_shell("sleep 0.3")?;
        let settling_errors = runner.settle_relay("/bin/mount", relay);
        let lingering_count = runner.lingering_relays().len();
        thread::sleep(Duration::from_secs(1));

        let reaping_errors = reap_relays("/bin/udevadm", &mut runner.lingering_relays());

        assert!(settling_errors.is_empty(), "{settling_errors:?}");
        assert_eq!(lingering_count, 1);
        assert!(reaping_errors.is_empty(), "{reaping_errors:?}");
        assert!(runner.lingering_relays().is_empty());
        Ok(())
    }

    #[test]
    fn a_reaping_keeps_every_running_relay_beside_a_failed_one() -> Result<(), io::Error> {
        let mut first_failed_relay = try_spawn_shell("exit 1")?;
        let mut second_failed_relay = try_spawn_shell("exit 2")?;
        first_failed_relay.wait()?;
        second_failed_relay.wait()?;
        let running_relay = try_spawn_shell("sleep 5")?;
        let mut relays = vec![first_failed_relay, running_relay, second_failed_relay];

        let errors = reap_relays("/bin/mount", &mut relays);

        let running_count = relays.len();
        for mut relay in relays {
            relay.kill()?;
            relay.wait()?;
        }
        assert_eq!(errors.len(), 2);
        assert_eq!(running_count, 1);
        Ok(())
    }
}
