use core::fmt;
use std::io::Write as _;
use std::process::Command;
use std::process::Stdio;

use transition_application::port::card_reader;
use transition_application::port::card_reader::CardChallenge;

const CLIENT_DATA_HASH: &str = "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
const USER_NAME: &str = "owner";
const USER_IDENTIFIER: &str = "b3duZXI=";
const ASSERTION_LINES: usize = 6;

#[derive(Debug)]
pub struct Error {
    program: String,
    description: String,
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "{}: {}", self.program, self.description)
    }
}

impl core::error::Error for Error {}

fn program_error(program: &str, description: &impl ToString) -> Error {
    Error {
        program: program.to_owned(),
        description: description.to_string(),
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct CardReader;

impl From<()> for CardReader {
    fn from((): ()) -> Self {
        Self
    }
}

fn try_run(program: &str, arguments: &[&str], input: &str) -> Result<String, Error> {
    let mut child = Command::new(program)
        .args(arguments)
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::inherit())
        .spawn()
        .map_err(|error| program_error(program, &error))?;
    if let Some(mut stdin) = child.stdin.take() {
        stdin
            .write_all(input.as_bytes())
            .map_err(|error| program_error(program, &error))?;
    }
    let output = child
        .wait_with_output()
        .map_err(|error| program_error(program, &error))?;
    if !output.status.success() {
        return Err(program_error(program, &output.status));
    }
    Ok(String::from_utf8_lossy(&output.stdout).into_owned())
}

fn try_list_devices() -> Result<Vec<String>, Error> {
    let listing = try_run("fido2-token", &["-L"], "")?;
    let devices: Vec<String> = listing
        .lines()
        .filter_map(|line| line.split_once(": "))
        .map(|(device, _)| device.to_owned())
        .collect();
    if devices.is_empty() {
        return Err(program_error("fido2-token", &"no card is plugged in"));
    }
    Ok(devices)
}

pub fn secrets(answer: &str) -> Vec<String> {
    answer
        .lines()
        .skip(ASSERTION_LINES - 1)
        .step_by(ASSERTION_LINES)
        .map(str::to_owned)
        .collect()
}

fn touch_request() {
    writeln!(std::io::stderr(), "Touch the card.").ok();
}

impl card_reader::CardReader for CardReader {
    type Error = Error;

    fn try_make_credential(&self, relying_party: &str) -> Result<(), Self::Error> {
        let devices = try_list_devices()?;
        let [device] = devices.as_slice() else {
            return Err(program_error(
                "fido2-token",
                &"more than one card is plugged in, so plug in only the card to enroll",
            ));
        };
        let input =
            format!("{CLIENT_DATA_HASH}\n{relying_party}\n{USER_NAME}\n{USER_IDENTIFIER}\n");
        touch_request();
        try_run("fido2-cred", &["-M", "-r", "-h", device], &input).map(|_| ())
    }

    fn try_read_secrets(&self, challenge: &CardChallenge) -> Result<Vec<String>, Self::Error> {
        let input = format!(
            "{CLIENT_DATA_HASH}\n{}\n{}\n",
            challenge.relying_party, challenge.salt
        );
        let mut found_secrets = Vec::new();
        for device in try_list_devices()? {
            touch_request();
            if let Ok(answer) = try_run("fido2-assert", &["-G", "-r", "-h", &device], &input) {
                found_secrets.extend(secrets(&answer));
            }
        }
        Ok(found_secrets)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_secret_of_every_assertion_is_its_sixth_line() {
        let answer =
            "hash\nrp\ndata\nsignature\nuser\nfirst\nhash\nrp\ndata\nsignature\nuser\nsecond\n";

        assert_eq!(
            secrets(answer),
            vec!["first".to_owned(), "second".to_owned()]
        );
    }
}
