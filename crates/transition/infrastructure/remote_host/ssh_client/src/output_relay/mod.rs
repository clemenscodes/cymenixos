use std::io;
use std::io::Read;
use std::io::Write;
use std::process::Child;
use std::process::Command;
use std::process::ExitStatus;
use std::process::Stdio;
use std::sync::Arc;
use std::sync::Mutex;
use std::sync::PoisonError;
use std::thread;
use std::thread::JoinHandle;

const TAIL_LINES: usize = 40;
const TAIL_BYTES: usize = 16_384;
const CHUNK_BYTES: usize = 4096;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
enum Stream {
    Output,
    Error,
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct RelayOutcome {
    pub status: ExitStatus,
    pub tail: String,
}

impl RelayOutcome {
    #[must_use]
    pub fn description(&self, command_text: &str) -> String {
        if self.tail.is_empty() {
            return format!("{command_text}: {}", self.status);
        }
        format!("{command_text}: {}\n{}", self.status, self.tail)
    }
}

fn tail_text(bytes: &[u8]) -> String {
    let text = String::from_utf8_lossy(bytes);
    let lines: Vec<&str> = text
        .lines()
        .map(|line| line.trim_end_matches('\r'))
        .filter(|line| !line.trim().is_empty())
        .collect();
    let first = lines.len().saturating_sub(TAIL_LINES);
    lines.get(first..).unwrap_or_default().join("\n")
}

fn relay_chunk(stream: Stream, chunk: &[u8]) {
    match stream {
        Stream::Output => {
            let mut output = io::stdout().lock();
            output.write_all(chunk).ok();
            output.flush().ok();
        }
        Stream::Error => {
            let mut output = io::stderr().lock();
            output.write_all(chunk).ok();
            output.flush().ok();
        }
    }
}

fn relay_thread(
    mut source: impl Read + Send + 'static,
    stream: Stream,
    tail: Arc<Mutex<Vec<u8>>>,
) -> JoinHandle<()> {
    thread::spawn(move || {
        let mut chunk = [0_u8; CHUNK_BYTES];
        while let Ok(size) = source.read(&mut chunk) {
            let Some(bytes) = chunk.get(..size).filter(|bytes| !bytes.is_empty()) else {
                break;
            };
            relay_chunk(stream, bytes);
            let mut tail_bytes = tail.lock().unwrap_or_else(PoisonError::into_inner);
            tail_bytes.extend_from_slice(bytes);
            let excess = tail_bytes.len().saturating_sub(TAIL_BYTES);
            tail_bytes.drain(..excess);
        }
    })
}

pub fn spawn(command: &mut Command) -> io::Result<Child> {
    command
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
}

pub fn wait(mut child: Child) -> io::Result<RelayOutcome> {
    let tail = Arc::new(Mutex::new(Vec::new()));
    let mut relays = Vec::new();
    if let Some(output) = child.stdout.take() {
        relays.push(relay_thread(output, Stream::Output, Arc::clone(&tail)));
    }
    if let Some(error) = child.stderr.take() {
        relays.push(relay_thread(error, Stream::Error, Arc::clone(&tail)));
    }
    let status = child.wait()?;
    for relay in relays {
        relay.join().ok();
    }
    let tail_bytes = tail.lock().unwrap_or_else(PoisonError::into_inner);
    Ok(RelayOutcome {
        status,
        tail: tail_text(&tail_bytes),
    })
}

pub fn run(command: &mut Command) -> io::Result<RelayOutcome> {
    wait(spawn(command)?)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn fixture_ssh(script: &str) -> Command {
        let mut command = Command::new("sh");
        command.args(["-c", script]).stdin(Stdio::null());
        command
    }

    #[test]
    fn a_failing_remote_program_names_its_output_and_its_error_in_the_description() {
        let mut command = fixture_ssh(
            "echo 'install: disk prepared'; sleep 0.2; echo 'install: no card' >&2; exit 1",
        );

        let outcome = run(&mut command).map_err(|error| error.to_string());

        let description = outcome.map(|relayed| {
            (
                relayed.status.success(),
                relayed.description("cymenixos install"),
            )
        });
        assert_eq!(
            description,
            Ok((
                false,
                "cymenixos install: exit status: 1\ninstall: disk prepared\ninstall: no card"
                    .to_owned()
            ))
        );
    }

    #[test]
    fn a_long_output_retains_its_last_lines() {
        let mut command = fixture_ssh("seq 1 100");

        let outcome = run(&mut command).map_err(|error| error.to_string());

        let tail = outcome.map(|relayed| relayed.tail);
        let expectation = (61..=100)
            .map(|line| line.to_string())
            .collect::<Vec<_>>()
            .join("\n");
        assert_eq!(tail, Ok(expectation));
    }

    #[test]
    fn a_silent_failure_names_its_status_alone() {
        let mut command = fixture_ssh("exit 3");

        let outcome = run(&mut command).map_err(|error| error.to_string());

        let description = outcome.map(|relayed| relayed.description("true"));
        assert_eq!(description, Ok("true: exit status: 3".to_owned()));
    }
}
