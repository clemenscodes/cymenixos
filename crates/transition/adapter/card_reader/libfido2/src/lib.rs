use core::fmt;
use std::io::Write as _;
use std::process::Command;
use std::process::Stdio;

use transition_application::port::card_reader;
use transition_application::port::card_reader::CardChallenge;
use transition_application::port::card_reader::CredentialAbsence;

const CLIENT_DATA_HASH: &str = "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
const USER_NAME: &str = "owner";
const USER_IDENTIFIER: &str = "b3duZXI=";
const ASSERTION_LINES: usize = 6;
const CREDENTIAL_ABSENCE_ERROR: &str = "FIDO_ERR_NO_CREDENTIALS";

enum AssertionOutcome {
    Secrets(Vec<String>),
    CredentialAbsence,
    Refusal,
}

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

fn try_assert(device: &CardDevice, input: &str) -> Result<AssertionOutcome, Error> {
    let output = Command::new("fido2-assert")
        .args(["-G", "-r", "-h", &device.path])
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
        .and_then(|mut child| {
            if let Some(mut stdin) = child.stdin.take() {
                stdin.write_all(input.as_bytes())?;
            }
            child.wait_with_output()
        })
        .map_err(|error| program_error("fido2-assert", &error))?;
    if output.status.success() {
        let answer = String::from_utf8_lossy(&output.stdout).into_owned();
        return Ok(AssertionOutcome::Secrets(secrets(&answer)));
    }
    let complaint = String::from_utf8_lossy(&output.stderr);
    if complaint.contains(CREDENTIAL_ABSENCE_ERROR) {
        return Ok(AssertionOutcome::CredentialAbsence);
    }
    std::io::stderr().write_all(&output.stderr).ok();
    Ok(AssertionOutcome::Refusal)
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
struct CardDevice {
    path: String,
    description: String,
}

impl fmt::Display for CardDevice {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "FIDO2 of {} at {}", self.description, self.path)
    }
}

fn card_devices(listing: &str) -> Vec<CardDevice> {
    listing
        .lines()
        .filter_map(|line| line.split_once(": "))
        .map(|(path, rest)| CardDevice {
            path: path.to_owned(),
            description: rest
                .rsplit_once('(')
                .map_or(rest, |(_, name)| name.trim_end_matches(')'))
                .to_owned(),
        })
        .collect()
}

fn note(text: &str) {
    writeln!(std::io::stderr(), "{text}").ok();
}

fn try_make_device_credential(device: &CardDevice, relying_party: &str) -> Result<(), Error> {
    let input = format!("{CLIENT_DATA_HASH}\n{relying_party}\n{USER_NAME}\n{USER_IDENTIFIER}\n");
    note(&format!(
        "{device}: makes the resident credential of the relying party {relying_party}. It asks \
         for the FIDO2 PIN of the card, not its PIV PIN, and for a touch."
    ));
    try_run("fido2-cred", &["-M", "-r", "-h", &device.path], &input)?;
    Ok(())
}

fn try_list_devices() -> Result<Vec<CardDevice>, Error> {
    let listing = try_run("fido2-token", &["-L"], "")?;
    let devices = card_devices(&listing);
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

impl card_reader::CardReader for CardReader {
    type Error = Error;

    fn try_make_credential(&self, relying_party: &str) -> Result<(), Self::Error> {
        for device in try_list_devices()? {
            try_make_device_credential(&device, relying_party)?;
        }
        Ok(())
    }

    fn try_read_secrets(
        &self,
        challenge: &CardChallenge,
        absence: CredentialAbsence,
    ) -> Result<Vec<String>, Self::Error> {
        let input = format!(
            "{CLIENT_DATA_HASH}\n{}\n{}\n",
            challenge.relying_party, challenge.salt
        );
        let mut found_secrets = Vec::new();
        let relying_party = &challenge.relying_party;
        for device in try_list_devices()? {
            let request = format!(
                "{device}: reads the hmac-secret of the relying party {relying_party}. No PIN, \
                 touch the card."
            );
            note(&request);
            let outcome = match try_assert(&device, &input)? {
                AssertionOutcome::CredentialAbsence if absence == CredentialAbsence::Creation => {
                    note(&format!(
                        "{device}: keeps no credential of the relying party {relying_party}."
                    ));
                    try_make_device_credential(&device, relying_party)?;
                    note(&request);
                    try_assert(&device, &input)?
                }
                outcome => outcome,
            };
            if let AssertionOutcome::Secrets(device_secrets) = outcome {
                found_secrets.extend(device_secrets);
            }
        }
        Ok(found_secrets)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_device_of_the_listing_names_its_product() {
        let listing =
            "/dev/hidraw5: vendor=0x1050, product=0x0407 (Yubico YubiKey OTP+FIDO+CCID)\n";

        let devices = card_devices(listing);

        let texts: Vec<String> = devices.iter().map(ToString::to_string).collect();
        assert_eq!(
            texts,
            vec!["FIDO2 of Yubico YubiKey OTP+FIDO+CCID at /dev/hidraw5".to_owned()]
        );
    }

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
