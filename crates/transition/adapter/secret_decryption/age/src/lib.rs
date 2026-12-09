use core::fmt;
use std::io;
use std::io::Write as _;
use std::process::Command;
use std::process::Stdio;

use transition_application::port::secret_decryption;

const PLUGIN_PROGRAM: &str = "age-plugin-yubikey";
const DECRYPTION_PROGRAM: &str = "age";
const IDENTITY_PREFIX: &str = "AGE-PLUGIN-YUBIKEY-";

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
pub struct SecretDecryption;

impl From<()> for SecretDecryption {
    fn from((): ()) -> Self {
        Self
    }
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
struct CardSlot {
    serial: String,
    slot: String,
}

fn card_slots(listing: &str) -> Vec<CardSlot> {
    listing
        .lines()
        .filter_map(|line| line.trim_start_matches('#').trim().strip_prefix("Serial: "))
        .filter_map(|rest| rest.split_once(", Slot: "))
        .map(|(serial, slot)| CardSlot {
            serial: serial.trim().to_owned(),
            slot: slot.trim().to_owned(),
        })
        .collect()
}

fn identity_lines(text: &str) -> Vec<String> {
    text.lines()
        .filter(|line| line.starts_with(IDENTITY_PREFIX))
        .map(str::to_owned)
        .collect()
}

fn try_run(program: &str, arguments: &[&str]) -> Result<String, Error> {
    let output = Command::new(program)
        .args(arguments)
        .stdin(Stdio::inherit())
        .stderr(Stdio::inherit())
        .output()
        .map_err(|error| program_error(program, &error))?;
    if !output.status.success() {
        return Err(program_error(program, &output.status));
    }
    String::from_utf8(output.stdout).map_err(|error| program_error(program, &error))
}

fn try_read_identities(encrypted_file: &str) -> Result<Vec<String>, Error> {
    let listing = try_run(PLUGIN_PROGRAM, &["--list-all"])?;
    let mut identities = Vec::new();
    for card_slot in card_slots(&listing) {
        let arguments = [
            "--identity",
            "--serial",
            card_slot.serial.as_str(),
            "--slot",
            card_slot.slot.as_str(),
        ];
        let text = try_run(PLUGIN_PROGRAM, &arguments)?;
        identities.extend(identity_lines(&text));
    }
    if identities.is_empty() {
        return Err(program_error(
            PLUGIN_PROGRAM,
            &format!("no card with a key of age decrypts {encrypted_file}"),
        ));
    }
    Ok(identities)
}

impl secret_decryption::SecretDecryption for SecretDecryption {
    type Error = Error;

    fn try_decrypt_secret(&self, encrypted_file: &str) -> Result<String, Self::Error> {
        writeln!(io::stderr(), "The card decrypts {encrypted_file}.").ok();
        let identities = try_read_identities(encrypted_file)?;
        let identity_text = identities.join("\n") + "\n";
        let mut decryption = Command::new(DECRYPTION_PROGRAM)
            .args(["--decrypt", "--identity", "-", encrypted_file])
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::inherit())
            .spawn()
            .map_err(|error| program_error(DECRYPTION_PROGRAM, &error))?;
        let mut input = decryption
            .stdin
            .take()
            .ok_or_else(|| program_error(DECRYPTION_PROGRAM, &"standard input absent"))?;
        input
            .write_all(identity_text.as_bytes())
            .map_err(|error| program_error(DECRYPTION_PROGRAM, &error))?;
        drop(input);
        let output = decryption
            .wait_with_output()
            .map_err(|error| program_error(DECRYPTION_PROGRAM, &error))?;
        if !output.status.success() {
            return Err(program_error(DECRYPTION_PROGRAM, &output.status));
        }
        String::from_utf8(output.stdout).map_err(|error| program_error(DECRYPTION_PROGRAM, &error))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_listing_of_the_plugin_names_every_slot_of_every_card() {
        let listing = "#       Serial: 31861924, Slot: 1\n\
                       #         Name: matcha\n\
                       age1yubikey1qfu5sktv22ysjtktcmuva3vly8q05jrfwaeqx90allej36ae9a5avrknrqd\n\
                       #       Serial: 27450112, Slot: 2\n";

        let slots = card_slots(listing);

        let expectation = vec![
            CardSlot {
                serial: "31861924".to_owned(),
                slot: "1".to_owned(),
            },
            CardSlot {
                serial: "27450112".to_owned(),
                slot: "2".to_owned(),
            },
        ];
        assert_eq!(slots, expectation);
    }

    #[test]
    fn only_the_lines_of_an_identity_of_the_plugin_are_identities() {
        let text = "# Recipient: age1yubikey1q\nAGE-PLUGIN-YUBIKEY-1ABC\n";

        let identities = identity_lines(text);

        assert_eq!(identities, vec!["AGE-PLUGIN-YUBIKEY-1ABC".to_owned()]);
    }
}
