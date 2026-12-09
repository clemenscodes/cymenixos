use core::fmt;
use std::io::Write as _;
use std::process::Command;
use std::process::Stdio;

use transition_application::port::secret_encryption;

const ENCRYPTION_PROGRAM: &str = "age";

#[derive(Debug)]
pub struct Error {
    description: String,
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "{ENCRYPTION_PROGRAM}: {}", self.description)
    }
}

impl core::error::Error for Error {}

fn program_error(description: &impl ToString) -> Error {
    Error {
        description: description.to_string(),
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct SecretEncryption;

impl From<()> for SecretEncryption {
    fn from((): ()) -> Self {
        Self
    }
}

fn encryption_arguments(recipients: &[String], encrypted_file: &str) -> Vec<String> {
    let mut arguments = vec!["--encrypt".to_owned(), "--armor".to_owned()];
    for recipient in recipients {
        arguments.push("--recipient".to_owned());
        arguments.push(recipient.clone());
    }
    arguments.push("--output".to_owned());
    arguments.push(encrypted_file.to_owned());
    arguments
}

impl secret_encryption::SecretEncryption for SecretEncryption {
    type Error = Error;

    fn try_encrypt_secret(
        &self,
        secret: &str,
        recipients: &[String],
        encrypted_file: &str,
    ) -> Result<(), Self::Error> {
        let mut encryption = Command::new(ENCRYPTION_PROGRAM)
            .args(encryption_arguments(recipients, encrypted_file))
            .stdin(Stdio::piped())
            .stderr(Stdio::inherit())
            .spawn()
            .map_err(|error| program_error(&error))?;
        let mut input = encryption
            .stdin
            .take()
            .ok_or_else(|| program_error(&"standard input absent"))?;
        input
            .write_all(secret.as_bytes())
            .map_err(|error| program_error(&error))?;
        drop(input);
        let status = encryption.wait().map_err(|error| program_error(&error))?;
        if !status.success() {
            return Err(program_error(&status));
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn every_recipient_precedes_the_output() {
        let recipients = vec![
            "age1yubikey1first".to_owned(),
            "age1yubikey1second".to_owned(),
        ];

        let arguments = encryption_arguments(&recipients, "/home/owner/oro/passphrase.age");

        let expectation = vec![
            "--encrypt",
            "--armor",
            "--recipient",
            "age1yubikey1first",
            "--recipient",
            "age1yubikey1second",
            "--output",
            "/home/owner/oro/passphrase.age",
        ];
        assert_eq!(arguments, expectation);
    }
}
