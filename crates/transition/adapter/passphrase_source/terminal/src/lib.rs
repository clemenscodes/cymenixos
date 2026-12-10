use core::fmt;
use std::io;
use std::io::BufRead as _;
use std::io::Write as _;
use std::process::Command;
use std::process::Stdio;

use transition_application::port::passphrase_source;

#[derive(Debug)]
pub enum Error {
    Input { cause: io::Error },
    Difference,
}

impl fmt::Display for Error {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Input { cause } => write!(formatter, "terminal: {cause}"),
            Self::Difference => write!(formatter, "terminal: the passphrases differ"),
        }
    }
}

impl core::error::Error for Error {}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct PassphraseSource;

impl From<()> for PassphraseSource {
    fn from((): ()) -> Self {
        Self
    }
}

fn echo_setting(setting: &str) {
    Command::new("stty")
        .arg(setting)
        .stdin(Stdio::inherit())
        .status()
        .ok();
}

impl passphrase_source::PassphraseSource for PassphraseSource {
    type Error = Error;

    fn try_read_passphrase(&self, prompt: &str) -> Result<String, Self::Error> {
        write!(io::stderr(), "{prompt}").ok();
        echo_setting("-echo");
        let mut line = String::new();
        let outcome = io::stdin().lock().read_line(&mut line);
        echo_setting("echo");
        writeln!(io::stderr()).ok();
        outcome.map_err(|cause| Error::Input { cause })?;
        Ok(line.trim_end_matches(['\r', '\n']).to_owned())
    }

    fn try_read_new_passphrase(&self, prompt: &str) -> Result<String, Self::Error> {
        let passphrase = self.try_read_passphrase(prompt)?;
        let repetition = self.try_read_passphrase("Passphrase again: ")?;
        if passphrase != repetition {
            return Err(Error::Difference);
        }
        Ok(passphrase)
    }

    fn stop_requests(&self) {}
}
