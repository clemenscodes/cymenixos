use core::fmt;
use std::env;
use std::io;
use std::io::BufRead as _;
use std::io::BufReader;
use std::io::Write as _;
use std::process::Child;
use std::process::Command;
use std::process::Stdio;
use std::sync::Mutex;
use std::sync::MutexGuard;

use rustix::io::Errno;
use rustix::process::Pid;
use rustix::process::Signal;
use rustix::process::kill_process;
use transition_application::port::source::passphrase;
use transition_application::window_heading::headed_prompt_text;
use transition_application::window_heading::headed_repetition_text;

const TIMEOUT_REPLY: &str = "ERR 83886142";
const TIMEOUT_TEXT: &str = "The window closed after its time ran out. Enter it again.";
const PROGRAM_VARIABLE: &str = "PINENTRY_PROGRAM";

#[derive(Debug)]
pub enum Error {
    ProgramAbsence,
    Exchange { cause: io::Error },
    Refusal { line: String },
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::ProgramAbsence => write!(formatter, "pinentry: {PROGRAM_VARIABLE} names none"),
            Self::Exchange { cause } => write!(formatter, "pinentry: {cause}"),
            Self::Refusal { line } => write!(formatter, "pinentry: {line}"),
        }
    }
}

impl core::error::Error for Error {}

#[derive(Debug, Default)]
pub struct PassphraseSource {
    requests: Mutex<Vec<Pid>>,
}

impl From<()> for PassphraseSource {
    fn from((): ()) -> Self {
        Self::default()
    }
}

impl PassphraseSource {
    fn requests(&self) -> MutexGuard<'_, Vec<Pid>> {
        match self.requests.lock() {
            Ok(requests) => requests,
            Err(poisoned) => poisoned.into_inner(),
        }
    }
}

fn escaped_text(text: &str) -> String {
    text.replace('%', "%25")
        .replace('\r', "%0D")
        .replace('\n', "%0A")
}

fn decoded_text(text: &str) -> String {
    let bytes = text.as_bytes();
    let mut decoded = Vec::with_capacity(bytes.len());
    let mut position = 0;
    while position < bytes.len() {
        let escape = bytes.get(position + 1..position + 3).and_then(|digits| {
            core::str::from_utf8(digits)
                .ok()
                .and_then(|hex| u8::from_str_radix(hex, 16).ok())
        });
        match (bytes[position], escape) {
            (b'%', Some(byte)) => {
                decoded.push(byte);
                position += 3;
            }
            (byte, _) => {
                decoded.push(byte);
                position += 1;
            }
        }
    }
    String::from_utf8_lossy(&decoded).into_owned()
}

fn passphrase_line(reply: &str) -> Result<String, Error> {
    let mut passphrase = String::new();
    for line in reply.lines() {
        if let Some(data) = line.strip_prefix("D ") {
            passphrase = decoded_text(data);
        } else if line.starts_with("ERR") {
            return Err(Error::Refusal {
                line: line.to_owned(),
            });
        }
    }
    Ok(passphrase)
}

impl PassphraseSource {
    fn try_read_answer(&self, prompt: &str, label: &str) -> Result<String, Error> {
        self.try_read_headed_answer(&headed_prompt_text(prompt), label)
    }

    fn try_read_headed_answer(&self, prompt: &str, label: &str) -> Result<String, Error> {
        let mut maybe_error_text = None;
        loop {
            match self.try_read_attempt(prompt, label, maybe_error_text) {
                Err(Error::Refusal { line }) if line.starts_with(TIMEOUT_REPLY) => {
                    eprintln!("cymenixos: the window closed after its time ran out; it asks again");
                    maybe_error_text = Some(TIMEOUT_TEXT);
                }
                outcome => return outcome,
            }
        }
    }

    fn try_read_attempt(
        &self,
        prompt: &str,
        label: &str,
        maybe_error_text: Option<&str>,
    ) -> Result<String, Error> {
        let program = env::var(PROGRAM_VARIABLE).map_err(|_| Error::ProgramAbsence)?;
        let mut child = Command::new(&program)
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .spawn()
            .map_err(|cause| Error::Exchange { cause })?;
        let request = Pid::from_child(&child);
        self.requests().push(request);
        let reply = try_exchange(&mut child, prompt, label, maybe_error_text);
        let ending = child.wait();
        self.requests().retain(|running| *running != request);
        let reply = reply?;
        ending.map_err(|cause| Error::Exchange { cause })?;
        passphrase_line(&reply)
    }
}

impl passphrase::PassphraseSource for PassphraseSource {
    type Error = Error;

    fn try_read_passphrase(&self, prompt: &str) -> Result<String, Self::Error> {
        self.try_read_answer(prompt, "Passphrase")
    }

    fn try_read_pin(&self, prompt: &str) -> Result<String, Self::Error> {
        self.try_read_answer(prompt, "PIN")
    }

    fn try_read_new_passphrase(&self, prompt: &str) -> Result<String, Self::Error> {
        let mut repetition_text = "Enter the passphrase again.";
        let passphrase = loop {
            let passphrase = self.try_read_passphrase(prompt)?;
            let repetition = self
                .try_read_headed_answer(&headed_repetition_text(repetition_text), "Passphrase")?;
            if passphrase == repetition {
                break passphrase;
            }
            eprintln!("cymenixos: the two passphrases differ; it asks again");
            repetition_text = "The two passphrases differed. Enter the passphrase again.";
        };
        Ok(passphrase)
    }

    fn stop_requests(&self) {
        let requests = self.requests().clone();
        for request in requests {
            match kill_process(request, Signal::TERM) {
                Ok(()) => {}
                Err(error) if error == Errno::SRCH => {}
                Err(error) => eprintln!("cymenixos: pinentry {request:?} not stopped: {error}"),
            }
        }
    }
}

fn try_exchange(
    child: &mut Child,
    prompt: &str,
    label: &str,
    maybe_error_text: Option<&str>,
) -> Result<String, Error> {
    let error_request = maybe_error_text
        .map(|error_text| format!("SETERROR {}\n", escaped_text(error_text)))
        .unwrap_or_default();
    let requests = format!(
        "SETDESC {}\nSETPROMPT {label}\n{error_request}GETPIN\nBYE\n",
        escaped_text(prompt.trim_end())
    );
    if let Some(mut input) = child.stdin.take() {
        input
            .write_all(requests.as_bytes())
            .map_err(|cause| Error::Exchange { cause })?;
    }
    let mut reply = String::new();
    if let Some(output) = child.stdout.take() {
        for line in BufReader::new(output).lines() {
            let line = line.map_err(|cause| Error::Exchange { cause })?;
            reply.push_str(&line);
            reply.push('\n');
        }
    }
    Ok(reply)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_reply_with_data_yields_its_decoded_passphrase() {
        let reply = "OK ready\nOK\nD pass%25word%0A\nOK\n";

        let passphrase = passphrase_line(reply);

        assert_eq!(passphrase.ok(), Some("pass%word\n".to_owned()));
    }

    #[test]
    fn a_reply_with_an_error_is_refused() {
        let reply = "OK ready\nERR 83886179 no agent gave the PIN\n";

        let outcome = passphrase_line(reply);

        assert!(outcome.is_err());
    }

    #[test]
    fn a_source_starts_without_a_running_request() {
        let source = PassphraseSource::from(());

        let requests = source.requests().clone();

        assert_eq!(requests, Vec::new());
    }

    #[test]
    fn a_prompt_escapes_its_percent_and_its_line_ends() {
        let text = escaped_text("50%\nmore");

        assert_eq!(text, "50%25%0Amore");
    }
}
