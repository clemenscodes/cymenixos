use core::fmt;
use std::io;
use std::io::Write as _;
use std::process::Command;
use std::process::Stdio;

use transition_application::port::secret_decryption;

const PLUGIN_PROGRAM: &str = "age-plugin-yubikey";
const DECRYPTION_PROGRAM: &str = "rage";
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

const DETAIL_PREFIXES: [&str; 3] = ["Name:", "PIN policy:", "Touch policy:"];
const RECIPIENT_PREFIX: &str = "age1yubikey1";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
struct CardSlot {
    serial: String,
    slot: String,
    details: Vec<String>,
    recipient: String,
}

impl fmt::Display for CardSlot {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(
            formatter,
            "PIV of the card with serial {}, slot {} of age-plugin-yubikey",
            self.serial, self.slot
        )?;
        if !self.details.is_empty() {
            write!(formatter, " ({})", self.details.join(", "))?;
        }
        if !self.recipient.is_empty() {
            write!(formatter, ", recipient {}", self.recipient)?;
        }
        Ok(())
    }
}

fn card_slots(listing: &str) -> Vec<CardSlot> {
    let mut slots: Vec<CardSlot> = Vec::new();
    for line in listing.lines() {
        let text = line.trim_start_matches('#').trim();
        if let Some((serial, slot)) = text
            .strip_prefix("Serial: ")
            .and_then(|rest| rest.split_once(", Slot: "))
        {
            slots.push(CardSlot {
                serial: serial.trim().to_owned(),
                slot: slot.trim().to_owned(),
                ..CardSlot::default()
            });
            continue;
        }
        let Some(card_slot) = slots.last_mut() else {
            continue;
        };
        if text.starts_with(RECIPIENT_PREFIX) {
            text.clone_into(&mut card_slot.recipient);
        } else if DETAIL_PREFIXES
            .iter()
            .any(|prefix| text.starts_with(prefix))
        {
            card_slot.details.push(text.to_owned());
        }
    }
    slots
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
        writeln!(io::stderr(), "Offered to age: the {card_slot}.").ok();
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
        let identities = try_read_identities(encrypted_file)?;
        writeln!(
            io::stderr(),
            "age decrypts {encrypted_file}: the PIV of the card whose recipient the file names \
             asks for its PIV PIN, not the FIDO2 PIN, and for a touch where its touch policy \
             demands one."
        )
        .ok();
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
                details: vec!["Name: matcha".to_owned()],
                recipient:
                    "age1yubikey1qfu5sktv22ysjtktcmuva3vly8q05jrfwaeqx90allej36ae9a5avrknrqd"
                        .to_owned(),
            },
            CardSlot {
                serial: "27450112".to_owned(),
                slot: "2".to_owned(),
                ..CardSlot::default()
            },
        ];
        assert_eq!(slots, expectation);
    }

    #[test]
    fn a_slot_names_its_card_its_policies_and_its_recipient() {
        let listing = "#       Serial: 31861924, Slot: 1\n\
                       #         Name: matcha\n\
                       #      Created: Sun, 01 Jan 2026 00:00:00 +0000\n\
                       #   PIN policy: Once   (A PIN is required once per session, if set)\n\
                       # Touch policy: Always (A physical touch is required for every decryption)\n\
                       age1yubikey1q\n";

        let slots = card_slots(listing);

        let expectation = "PIV of the card with serial 31861924, slot 1 of age-plugin-yubikey \
                           (Name: matcha, PIN policy: Once   (A PIN is required once per session, \
                           if set), Touch policy: Always (A physical touch is required for every \
                           decryption)), recipient age1yubikey1q";
        assert_eq!(
            slots.first().map(ToString::to_string).as_deref(),
            Some(expectation)
        );
    }

    #[test]
    fn only_the_lines_of_an_identity_of_the_plugin_are_identities() {
        let text = "# Recipient: age1yubikey1q\nAGE-PLUGIN-YUBIKEY-1ABC\n";

        let identities = identity_lines(text);

        assert_eq!(identities, vec!["AGE-PLUGIN-YUBIKEY-1ABC".to_owned()]);
    }
}
