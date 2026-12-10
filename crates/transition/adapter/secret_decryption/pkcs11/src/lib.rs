pub mod card_key;
pub mod decryption_reach;
pub mod error;
pub mod key_agreement;
pub mod parts;
pub mod piv_stanza;
pub mod race_decision;
pub mod token_identity;
pub mod token_place;
pub mod token_session;
pub mod worker_outcome;

use std::env;
use std::fs;
use std::io;
use std::io::Read as _;
use std::os::unix::fs::FileTypeExt as _;
use std::os::unix::process::CommandExt as _;
use std::path::Path;
use std::process::Child;
use std::process::Command;
use std::process::Output;
use std::process::Stdio;
use std::sync::mpsc;

use age::DecryptError;
use age::Decryptor;
use age::Identity;
use age::armor::ArmoredReader;
use rustix::io::Errno;
use rustix::process::Pid;
use rustix::process::Signal;
use rustix::process::kill_process_group;
use transition_application::port::passphrase_source::PassphraseSource;
use transition_application::port::secret_decryption;

use decryption_reach::DecryptionReach;
use error::Error;
use parts::SecretDecryptionParts;
use race_decision::RaceDecision;
use token_identity::TokenIdentity;
use token_place::TokenPlace;
use token_session::TokenSession;
use token_session::parts::TokenSessionParts;
use worker_outcome::WorkerOutcome;

const RUNTIME_VARIABLE: &str = "XDG_RUNTIME_DIR";
const PERSON_VARIABLE: &str = "SUDO_UID";
const FORWARDED_DIRECTORY: &str = "p11-kit-remote";
const FORWARDED_SOCKET: &str = "pkcs11";

pub struct SecretDecryption<P> {
    reach: DecryptionReach,
    passphrase_source: P,
}

impl<P> From<SecretDecryptionParts<P>> for SecretDecryption<P> {
    fn from(parts: SecretDecryptionParts<P>) -> Self {
        let SecretDecryptionParts {
            reach,
            passphrase_source,
        } = parts;
        Self {
            reach,
            passphrase_source,
        }
    }
}

fn file_error(path: &Path, error: &io::Error) -> Error {
    Error::File {
        path: path.display().to_string(),
        description: error.to_string(),
    }
}

#[must_use]
pub fn maybe_session_directory(
    maybe_runtime_directory: Option<String>,
    maybe_person: Option<String>,
) -> Option<String> {
    if maybe_runtime_directory.is_some() {
        return maybe_runtime_directory;
    }
    maybe_person.map(|person| format!("/run/user/{person}"))
}

fn try_read_variable(variable: &str) -> Result<Option<String>, Error> {
    match env::var(variable) {
        Ok(value) => Ok(Some(value)),
        Err(env::VarError::NotPresent) => Ok(None),
        Err(error) => Err(Error::Decryption {
            path: variable.to_owned(),
            description: error.to_string(),
        }),
    }
}

fn try_read_runtime_directory() -> Result<String, Error> {
    let maybe_runtime_directory = try_read_variable(RUNTIME_VARIABLE)?;
    let maybe_person = try_read_variable(PERSON_VARIABLE)?;
    maybe_session_directory(maybe_runtime_directory, maybe_person).ok_or_else(|| {
        Error::VariableAbsence {
            variable: format!("{RUNTIME_VARIABLE} or {PERSON_VARIABLE}"),
        }
    })
}

fn try_read_places(runtime_directory: &str) -> Result<Vec<TokenPlace>, Error> {
    let mut places = vec![TokenPlace::Here];
    let directory = Path::new(runtime_directory).join(FORWARDED_DIRECTORY);
    let entries = match fs::read_dir(&directory) {
        Ok(entries) => entries,
        Err(error) if error.kind() == io::ErrorKind::NotFound => return Ok(places),
        Err(error) => return Err(file_error(&directory, &error)),
    };
    let mut names = Vec::new();
    for entry in entries {
        let entry = entry.map_err(|error| file_error(&directory, &error))?;
        let socket = entry.path().join(FORWARDED_SOCKET);
        let metadata = match fs::metadata(&socket) {
            Ok(metadata) => metadata,
            Err(error) if error.kind() == io::ErrorKind::NotFound => continue,
            Err(error) => return Err(file_error(&socket, &error)),
        };
        if metadata.file_type().is_socket() {
            names.push(entry.file_name().to_string_lossy().into_owned());
        }
    }
    names.sort();
    places.extend(names.into_iter().map(|name| TokenPlace::Machine { name }));
    Ok(places)
}

fn decryption_error(encrypted_file: &str, error: &impl ToString) -> Error {
    Error::Decryption {
        path: encrypted_file.to_owned(),
        description: error.to_string(),
    }
}

fn place_names(places: &[TokenPlace]) -> Vec<String> {
    places.iter().map(ToString::to_string).collect()
}

fn stop_worker(place: &TokenPlace, worker: Pid) {
    match kill_process_group(worker, Signal::TERM) {
        Ok(()) => {}
        Err(error) if error == Errno::SRCH => {}
        Err(error) => eprintln!("cymenixos: worker of {place} not stopped: {error}"),
    }
}

fn worker_plaintext(place: &TokenPlace, output: io::Result<Output>) -> Result<String, Error> {
    let worker_error = |description: &dyn ToString| Error::Worker {
        place: place.to_string(),
        description: description.to_string(),
    };
    let output = output.map_err(|error| worker_error(&error))?;
    if !output.status.success() {
        return Err(worker_error(&output.status));
    }
    String::from_utf8(output.stdout).map_err(|error| worker_error(&error))
}

#[must_use]
pub fn maybe_winner(outcomes: &[WorkerOutcome]) -> Option<&WorkerOutcome> {
    outcomes.iter().find(|outcome| outcome.plaintext.is_ok())
}

impl<P: PassphraseSource> SecretDecryption<P> {
    fn try_decrypt_with_token(
        &self,
        place: &TokenPlace,
        encrypted_file: &str,
    ) -> Result<String, Error> {
        let variable = place.module_variable();
        let module = env::var(variable).map_err(|_| Error::VariableAbsence {
            variable: variable.to_owned(),
        })?;
        let parts = TokenSessionParts {
            module: &module,
            place,
            encrypted_file,
            passphrase_source: &self.passphrase_source,
        };
        let session = TokenSession::try_from(parts)?;
        let path = Path::new(encrypted_file);
        let content = fs::read(path).map_err(|error| file_error(path, &error))?;
        let reader = ArmoredReader::new(content.as_slice());
        let decryptor =
            Decryptor::new(reader).map_err(|error| decryption_error(encrypted_file, &error))?;
        let identity = TokenIdentity::from(&session);
        let identities = core::iter::once(&identity as &dyn Identity);
        let mut stream = match decryptor.decrypt(identities) {
            Ok(stream) => stream,
            Err(DecryptError::NoMatchingKeys) => {
                return Err(Error::Token {
                    place: place.to_string(),
                    description: format!("no key of {encrypted_file}"),
                });
            }
            Err(error) => {
                return Err(match identity.maybe_error() {
                    Some(token_error) => token_error,
                    None => decryption_error(encrypted_file, &error),
                });
            }
        };
        let mut plaintext = String::new();
        stream
            .read_to_string(&mut plaintext)
            .map_err(|error| decryption_error(encrypted_file, &error))?;
        Ok(plaintext)
    }
}

fn try_race(program: &str, encrypted_file: &str) -> Result<String, Error> {
    let runtime_directory = try_read_runtime_directory()?;
    let places = try_read_places(&runtime_directory)?;
    let names = place_names(&places).join(", ");
    eprintln!("cymenixos: PIV of {names} race for {encrypted_file}");
    let mut workers = Vec::new();
    for place in &places {
        let environment = place.environment(&runtime_directory);
        let argument = place.argument();
        let worker = Command::new(program)
            .arg0("cymenixos")
            .args(["card", "decryption", encrypted_file, "--place", argument])
            .envs(environment)
            .stdin(Stdio::null())
            .stdout(Stdio::piped())
            .stderr(Stdio::inherit())
            .process_group(0)
            .spawn()
            .map_err(|error| Error::Worker {
                place: place.to_string(),
                description: error.to_string(),
            })?;
        workers.push(worker);
    }
    let worker_groups: Vec<Pid> = workers.iter().map(Pid::from_child).collect();
    let outcomes = race_outcomes(&places, workers, &worker_groups)?;
    let refusal = Error::Refusal {
        path: encrypted_file.to_owned(),
        places: place_names(&places),
    };
    let Some(winner) = maybe_winner(&outcomes) else {
        return Err(refusal);
    };
    let Some(place) = places.get(winner.position) else {
        return Err(refusal);
    };
    eprintln!("cymenixos: {place} decrypted {encrypted_file}");
    winner.plaintext.clone()
}

fn race_outcomes(
    places: &[TokenPlace],
    workers: Vec<Child>,
    worker_groups: &[Pid],
) -> Result<Vec<WorkerOutcome>, Error> {
    let (sender, receiver) = mpsc::channel();
    let mut outcomes = Vec::new();
    std::thread::scope(|scope| {
        let mut handles = Vec::new();
        for (position, (worker, place)) in workers.into_iter().zip(places).enumerate() {
            let sender = sender.clone();
            let handle = scope.spawn(move || {
                let output = worker.wait_with_output();
                let plaintext = worker_plaintext(place, output);
                let outcome = WorkerOutcome {
                    position,
                    plaintext,
                };
                sender.send(outcome).map_err(|error| Error::Worker {
                    place: place.to_string(),
                    description: error.to_string(),
                })
            });
            handles.push(handle);
        }
        drop(sender);
        let mut decision = RaceDecision::Open;
        for outcome in &receiver {
            outcomes.push(outcome);
            if decision == RaceDecision::Open && maybe_winner(&outcomes).is_some() {
                decision = RaceDecision::Closed;
                let finished: Vec<usize> = outcomes.iter().map(|done| done.position).collect();
                for (position, (place, worker)) in places.iter().zip(worker_groups).enumerate() {
                    if !finished.contains(&position) {
                        stop_worker(place, *worker);
                    }
                }
            }
        }
        for handle in handles {
            match handle.join() {
                Ok(outcome) => outcome?,
                Err(_) => {
                    return Err(Error::Worker {
                        place: "the race".to_owned(),
                        description: "thread panicked".to_owned(),
                    });
                }
            }
        }
        Ok(())
    })?;
    Ok(outcomes)
}

impl<P: PassphraseSource> secret_decryption::SecretDecryption for SecretDecryption<P> {
    type Error = Error;

    fn try_decrypt_secret(&self, encrypted_file: &str) -> Result<String, Self::Error> {
        match &self.reach {
            DecryptionReach::Race { program } => try_race(program, encrypted_file),
            DecryptionReach::Place { place } => self.try_decrypt_with_token(place, encrypted_file),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn outcome_factory(position: usize, plaintext: Result<&str, &str>) -> WorkerOutcome {
        WorkerOutcome {
            position,
            plaintext: plaintext
                .map(str::to_owned)
                .map_err(|description| Error::Worker {
                    place: "the card here".to_owned(),
                    description: description.to_owned(),
                }),
        }
    }

    #[test]
    fn the_runtime_directory_of_the_session_wins() {
        let maybe_runtime_directory = Some("/run/user/1000".to_owned());
        let maybe_person = Some("1001".to_owned());

        let directory = maybe_session_directory(maybe_runtime_directory, maybe_person);

        assert_eq!(directory, Some("/run/user/1000".to_owned()));
    }

    #[test]
    fn under_sudo_the_runtime_directory_is_that_of_the_person() {
        let maybe_person = Some("1000".to_owned());

        let directory = maybe_session_directory(None, maybe_person);

        assert_eq!(directory, Some("/run/user/1000".to_owned()));
    }

    #[test]
    fn the_first_worker_that_decrypts_wins_the_race() {
        let outcomes = [
            outcome_factory(2, Err("no token")),
            outcome_factory(0, Ok("passphrase")),
            outcome_factory(1, Ok("passphrase")),
        ];

        let winner = maybe_winner(&outcomes);

        assert_eq!(winner.map(|outcome| outcome.position), Some(0));
    }

    #[test]
    fn a_race_whose_workers_all_failed_has_no_winner() {
        let outcomes = [
            outcome_factory(0, Err("no token")),
            outcome_factory(1, Err("PIN refused")),
        ];

        let winner = maybe_winner(&outcomes);

        assert_eq!(winner, None);
    }
}
