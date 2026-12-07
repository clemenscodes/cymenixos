mod error;

use std::fs::File;
use std::fs::OpenOptions;
use std::io;
use std::io::Read;
use std::io::Write;
use std::path::Path;
use std::process;
use std::process::ExitStatus;
use std::process::Stdio;
use std::thread;

use plan_application::command::Command;
use plan_application::port::program_runner;
use plan_application::program_outcome::ProgramOutcome;

pub use error::Error;
use error::parts::ErrorParts;

const KERNEL_LOG_PATH: &str = "/dev/kmsg";
const INIT_PROCESS: u32 = 1;
const RECORD_LIMIT: usize = 900;
const CHUNK_SIZE: usize = 4096;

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

fn try_write_record(kernel_log: &File, program_name: &str, line: &[u8]) -> io::Result<()> {
    let text = String::from_utf8_lossy(line);
    let record = format!("<6>cymenixos: {program_name}: {text}\n");
    let mut writer = kernel_log;
    writer.write_all(record.as_bytes())
}

fn try_relay(
    mut source: impl Read,
    mut console: impl Write,
    kernel_log: &File,
    program_name: &str,
) -> io::Result<()> {
    let mut chunk = [0_u8; CHUNK_SIZE];
    let mut line = Vec::new();
    loop {
        let length = source.read(&mut chunk)?;
        if length == 0 {
            break;
        }
        let received = &chunk[..length];
        console.write_all(received)?;
        console.flush()?;
        for &byte in received {
            if byte == b'\n' {
                try_write_record(kernel_log, program_name, &line)?;
                line.clear();
            } else if line.len() < RECORD_LIMIT {
                line.push(byte);
            }
        }
    }
    if !line.is_empty() {
        try_write_record(kernel_log, program_name, &line)?;
    }
    Ok(())
}

fn try_relay_program(
    process_command: &mut process::Command,
    program: &str,
) -> Result<ExitStatus, Error> {
    let kernel_log = OpenOptions::new()
        .write(true)
        .open(KERNEL_LOG_PATH)
        .map_err(|source| runner_error(program, &source))?;
    let program_name = Path::new(program)
        .file_name()
        .map_or(program.to_owned(), |name| {
            name.to_string_lossy().into_owned()
        });
    process_command
        .stdout(Stdio::piped())
        .stderr(Stdio::piped());
    let mut child = process_command
        .spawn()
        .map_err(|source| runner_error(program, &source))?;
    let Some(output) = child.stdout.take() else {
        return Err(runner_error(program, &"no standard output to relay"));
    };
    let Some(error_output) = child.stderr.take() else {
        return Err(runner_error(program, &"no standard error to relay"));
    };
    thread::scope(|scope| {
        let output_relay =
            scope.spawn(|| try_relay(output, io::stdout(), &kernel_log, &program_name));
        let error_relay =
            scope.spawn(|| try_relay(error_output, io::stderr(), &kernel_log, &program_name));
        let status = child
            .wait()
            .map_err(|source| runner_error(program, &source))?;
        for relay in [output_relay, error_relay] {
            relay
                .join()
                .map_err(|_| runner_error(program, &"the relay of its output stopped"))?
                .map_err(|source| runner_error(program, &source))?;
        }
        Ok(status)
    })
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
            try_relay_program(&mut process_command, program)?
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

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_relay_copies_every_byte_and_writes_every_line_as_a_record() {
        let directory = std::env::temp_dir();
        let record_path = directory.join("cymenixos-relay-records");
        let kernel_log = File::create(&record_path);
        let source: &[u8] = b"PIN: \nunlocked\npartial";
        let mut console = Vec::new();

        let outcome = kernel_log
            .and_then(|log| try_relay(source, &mut console, &log, "unlock"))
            .and_then(|()| std::fs::read_to_string(&record_path));

        let expectation = "<6>cymenixos: unlock: PIN: \n\
                           <6>cymenixos: unlock: unlocked\n\
                           <6>cymenixos: unlock: partial\n"
            .to_owned();
        assert_eq!(outcome.map_err(|error| error.to_string()), Ok(expectation));
        assert_eq!(console, b"PIN: \nunlocked\npartial");
    }
}
