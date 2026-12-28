pub mod card_key;
pub mod card_release;
pub mod error;
pub mod key_agreement;
pub mod parts;
pub mod piv_stanza;
pub mod sealed_document;
pub mod token_agreement;
pub mod token_environment;
pub mod token_identity;
pub mod token_probe;
pub mod token_session;
pub mod touch_announcement;

use std::env;
use std::fs;
use std::io;
use std::io::BufRead as _;
use std::io::BufReader;
use std::io::IsTerminal as _;
use std::io::Read as _;
use std::os::unix::fs::FileTypeExt as _;
use std::os::unix::net::UnixStream;
use std::os::unix::process::CommandExt as _;
use std::path::Path;
use std::process::Child;
use std::process::ChildStderr;
use std::process::ChildStdin;
use std::process::Command;
use std::process::Output;
use std::process::Stdio;
use std::str::FromStr as _;
use std::sync::mpsc;

use age::DecryptError;
use age::Decryptor;
use age::Identity;
use age::armor::ArmoredReader;
use age::x25519;
use rustix::io::Errno;
use rustix::process::Gid;
use rustix::process::Pid;
use rustix::process::Signal;
use rustix::process::Uid;
use rustix::process::kill_current_process_group;
use rustix::process::kill_process_group;
use transition_application::card::race_decision::RaceDecision;
use transition_application::port::secret::decryption;
use transition_application::port::secret::decryption::card_recipient::CardRecipient;
use transition_application::port::secret::decryption::decryption_subject::DecryptionSubject;
use transition_application::port::secret::decryption::location_recipients::LocationRecipients;
use transition_application::port::secret::decryption::plaintext_answer::PlaintextAnswer;
use transition_application::port::secret::decryption::plaintext_outcome::PlaintextOutcome;
use transition_application::port::secret::decryption::session_outcome::SessionOutcome;
use transition_application::port::secret::decryption::token_location::TokenLocation;

use card_release::AgentOwner;
use error::Error;
use key_agreement::KeyAgreement;
use parts::SecretDecryptionParts;
use sealed_document::SealedDocument;
use token_environment::agent_socket;
use token_environment::location_environment;
use token_environment::module_variable;
use token_identity::TokenIdentity;
use token_session::TokenSession;

const RUNTIME_VARIABLE: &str = "XDG_RUNTIME_DIR";
const ACCOUNT_VARIABLE: &str = "SUDO_UID";
const GROUP_VARIABLE: &str = "SUDO_GID";
const FORWARDED_DIRECTORY: &str = "p11-kit-remote";
const FORWARDED_SOCKET: &str = "pkcs11";

pub struct SecretDecryption {
    program: String,
}

impl From<SecretDecryptionParts> for SecretDecryption {
    fn from(parts: SecretDecryptionParts) -> Self {
        let SecretDecryptionParts { program } = parts;
        Self { program }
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
    maybe_account: Option<String>,
) -> Option<String> {
    if maybe_runtime_directory.is_some() {
        return maybe_runtime_directory;
    }
    maybe_account.map(|account| format!("/run/user/{account}"))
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
    let maybe_account = try_read_variable(ACCOUNT_VARIABLE)?;
    maybe_session_directory(maybe_runtime_directory, maybe_account).ok_or_else(|| {
        Error::VariableAbsence {
            variable: format!("{RUNTIME_VARIABLE} or {ACCOUNT_VARIABLE}"),
        }
    })
}

fn try_read_locations(runtime_directory: &str) -> Result<Vec<TokenLocation>, Error> {
    let mut locations = vec![TokenLocation::Here];
    let directory = Path::new(runtime_directory).join(FORWARDED_DIRECTORY);
    let entries = match fs::read_dir(&directory) {
        Ok(entries) => entries,
        Err(error) if error.kind() == io::ErrorKind::NotFound => return Ok(locations),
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
        if metadata.file_type().is_socket() && UnixStream::connect(&socket).is_ok() {
            names.push(entry.file_name().to_string_lossy().into_owned());
        }
    }
    names.sort();
    locations.extend(
        names
            .into_iter()
            .map(|name| TokenLocation::Machine { name }),
    );
    Ok(locations)
}

fn maybe_agent_owner() -> Option<AgentOwner> {
    if !rustix::process::geteuid().is_root() {
        return None;
    }
    let user = env::var(ACCOUNT_VARIABLE).ok()?.parse().ok()?;
    let group = env::var(GROUP_VARIABLE).ok()?.parse().ok()?;
    Some(AgentOwner {
        user: Uid::from_raw(user),
        group: Gid::from_raw(group),
    })
}

fn release_cards(locations: &[TokenLocation], runtime_directory: &str) {
    let maybe_owner = maybe_agent_owner();
    for location in locations {
        let agent_socket = agent_socket(location, runtime_directory);
        match card_release::try_release_card(Path::new(&agent_socket), maybe_owner) {
            Ok(()) => {}
            Err(error) if error.kind() == io::ErrorKind::NotFound => {}
            Err(error) => {
                eprintln!("cymenixos: the agent of {location} retained its card: {error}");
            }
        }
    }
}

fn decryption_error(encrypted_file: &str, error: &impl ToString) -> Error {
    Error::Decryption {
        path: encrypted_file.to_owned(),
        description: error.to_string(),
    }
}

fn stop_worker(location: &TokenLocation, worker: Pid) {
    match kill_process_group(worker, Signal::TERM) {
        Ok(()) => {}
        Err(error) if error == Errno::SRCH => {}
        Err(error) => eprintln!("cymenixos: worker of {location} not stopped: {error}"),
    }
}

fn worker_plaintexts(
    location: &TokenLocation,
    output: io::Result<Output>,
) -> Result<Vec<Vec<u8>>, Error> {
    let worker_error = |description: &dyn ToString| Error::Worker {
        location: location.to_string(),
        description: description.to_string(),
    };
    let output = output.map_err(|error| worker_error(&error))?;
    if !output.status.success() {
        return Err(worker_error(&output.status));
    }
    maybe_plaintexts(&output.stdout).ok_or_else(|| worker_error(&"no hexadecimal lines"))
}

fn plaintext_answer(plaintexts: Result<Vec<Vec<u8>>, Error>) -> PlaintextAnswer {
    match plaintexts {
        Ok(plaintexts) => PlaintextAnswer::Plaintexts { plaintexts },
        Err(error) => PlaintextAnswer::Failure {
            description: error.to_string(),
        },
    }
}

fn try_read_sealed_document(encrypted_file: &str) -> Result<SealedDocument, Error> {
    let path = Path::new(encrypted_file);
    let content = fs::read(path).map_err(|error| file_error(path, &error))?;
    SealedDocument::try_from(content.as_slice())
}

fn try_open_sealed_file(
    sealed_file: &[u8],
    identities: &[&dyn Identity],
) -> Result<Option<Vec<u8>>, DecryptError> {
    let reader = ArmoredReader::new(sealed_file);
    let decryptor = Decryptor::new(reader)?;
    let identity_list = identities.iter().copied();
    let mut stream = match decryptor.decrypt(identity_list) {
        Ok(stream) => stream,
        Err(DecryptError::NoMatchingKeys) => return Ok(None),
        Err(error) => return Err(error),
    };
    let mut plaintext = Vec::new();
    stream
        .read_to_end(&mut plaintext)
        .map_err(DecryptError::Io)?;
    Ok(Some(plaintext))
}

fn try_read_identities(identity_file: &str) -> Result<Vec<x25519::Identity>, Error> {
    let path = Path::new(identity_file);
    let content = fs::read_to_string(path).map_err(|error| file_error(path, &error))?;
    let mut identities = Vec::new();
    for line in content.lines() {
        let text = line.trim();
        if text.is_empty() || text.starts_with('#') {
            continue;
        }
        let identity = x25519::Identity::from_str(text).map_err(|error| Error::Identity {
            path: identity_file.to_owned(),
            description: error.to_owned(),
        })?;
        identities.push(identity);
    }
    Ok(identities)
}

const IDENTITY_SERIAL: &str = "identity";

fn try_read_identity_recipients(identity_file: &str) -> Result<Vec<CardRecipient>, Error> {
    let identities = try_read_identities(identity_file)?;
    Ok(identities
        .iter()
        .map(|identity| CardRecipient {
            serial: IDENTITY_SERIAL.to_owned(),
            recipient: identity.to_public().to_string(),
        })
        .collect())
}

#[must_use]
pub fn recipient_lines(card_recipients: &[CardRecipient]) -> String {
    let mut text = String::new();
    for card_recipient in card_recipients {
        text.push_str(&card_recipient.serial);
        text.push(' ');
        text.push_str(&card_recipient.recipient);
        text.push('\n');
    }
    text
}

#[must_use]
pub fn card_recipients(text: &str) -> Vec<CardRecipient> {
    text.lines()
        .filter_map(|line| line.split_once(' '))
        .map(|(serial, recipient)| CardRecipient {
            serial: serial.to_owned(),
            recipient: recipient.trim().to_owned(),
        })
        .collect()
}

fn forward_lines(stream: ChildStderr) -> std::thread::JoinHandle<()> {
    std::thread::spawn(move || {
        for line in BufReader::new(stream).lines().map_while(Result::ok) {
            eprintln!("{line}");
        }
    })
}

fn location_recipients(
    position: usize,
    location: &TokenLocation,
    output: io::Result<Output>,
) -> LocationRecipients {
    let recipients = match output {
        Ok(output) if output.status.success() => {
            let text = String::from_utf8_lossy(&output.stdout);
            card_recipients(&text)
        }
        Ok(output) => {
            eprintln!(
                "cymenixos: {location} names no recipient: {}",
                output.status
            );
            Vec::new()
        }
        Err(error) => {
            eprintln!("error: cymenixos: {location}: {error}");
            Vec::new()
        }
    };
    LocationRecipients {
        position,
        recipients,
    }
}

fn try_open_document(
    encrypted_file: &str,
    identities: &[&dyn Identity],
) -> Result<Option<Vec<u8>>, Error> {
    let document = try_read_sealed_document(encrypted_file)?;
    let mut maybe_error = None;
    for sealed_file in document.files() {
        match try_open_sealed_file(sealed_file, identities) {
            Ok(Some(plaintext)) => return Ok(Some(plaintext)),
            Ok(None) => {}
            Err(error) => maybe_error = Some(decryption_error(encrypted_file, &error)),
        }
    }
    match maybe_error {
        Some(last_error) => Err(last_error),
        None => Ok(None),
    }
}

fn try_decrypt_with_identity_file(
    encrypted_files: &[String],
    identity_file: &str,
) -> Result<Vec<Vec<u8>>, Error> {
    let stated_identities = try_read_identities(identity_file)?;
    let identities: Vec<&dyn Identity> = stated_identities
        .iter()
        .map(|identity| identity as &dyn Identity)
        .collect();
    let mut plaintexts = Vec::new();
    for encrypted_file in encrypted_files {
        let Some(plaintext) = try_open_document(encrypted_file, &identities)? else {
            return Err(Error::Identity {
                path: identity_file.to_owned(),
                description: format!("no key of {encrypted_file}"),
            });
        };
        plaintexts.push(plaintext);
    }
    Ok(plaintexts)
}

const HEXADECIMAL_DIGITS: &[u8; 16] = b"0123456789ABCDEF";

#[must_use]
pub fn worker_text(plaintexts: &[Vec<u8>]) -> String {
    let mut text = String::new();
    for plaintext in plaintexts {
        for byte in plaintext {
            text.push(char::from(HEXADECIMAL_DIGITS[usize::from(byte >> 4)]));
            text.push(char::from(HEXADECIMAL_DIGITS[usize::from(byte & 0x0F)]));
        }
        text.push('\n');
    }
    text
}

fn maybe_byte(pair: &[u8]) -> Option<u8> {
    let text = core::str::from_utf8(pair).ok()?;
    u8::from_str_radix(text, 16).ok()
}

#[must_use]
pub fn maybe_plaintexts(text: &[u8]) -> Option<Vec<Vec<u8>>> {
    let mut plaintexts = Vec::new();
    for line in text.split(|byte| *byte == b'\n') {
        if line.len() % 2 != 0 {
            return None;
        }
        let plaintext: Option<Vec<u8>> = line.chunks(2).map(maybe_byte).collect();
        plaintexts.push(plaintext?);
    }
    if plaintexts.last().is_some_and(Vec::is_empty) {
        plaintexts.pop();
    }
    Some(plaintexts)
}

fn worker_arguments(
    encrypted_files: &[String],
    location: &TokenLocation,
    purpose: &str,
) -> Vec<String> {
    let mut arguments = vec!["card".to_owned(), "decryption".to_owned()];
    arguments.extend(encrypted_files.iter().cloned());
    arguments.extend([
        "--location".to_owned(),
        location.argument().to_owned(),
        "--purpose".to_owned(),
        purpose.to_owned(),
    ]);
    arguments
}

fn try_decrypt_files<A: KeyAgreement>(
    agreement: &A,
    encrypted_files: &[String],
) -> Result<Vec<Vec<u8>>, Error> {
    let mut plaintexts = Vec::new();
    for encrypted_file in encrypted_files {
        let identity = TokenIdentity::from(agreement);
        let identities = [&identity as &dyn Identity];
        let outcome = try_open_document(encrypted_file, &identities);
        if let Some(token_error) = identity.maybe_error() {
            return Err(token_error);
        }
        let Some(plaintext) = outcome? else {
            return Err(Error::Token {
                location: agreement.location(),
                description: format!("no key of {encrypted_file}"),
            });
        };
        plaintexts.push(plaintext);
    }
    Ok(plaintexts)
}

fn watch_input() {
    if io::stdin().is_terminal() {
        return;
    }
    std::thread::spawn(|| {
        let mut input = Vec::new();
        if let Err(error) = io::stdin().read_to_end(&mut input) {
            eprintln!("cymenixos: standard input: {error}");
        }
        if let Err(error) = kill_current_process_group(Signal::TERM) {
            eprintln!("cymenixos: process group not stopped: {error}");
        }
    });
}

fn stop_silent_workers(
    locations: &[TokenLocation],
    worker_groups: &[Pid],
    finished_positions: &[usize],
) {
    for (position, (location, worker)) in locations.iter().zip(worker_groups).enumerate() {
        if !finished_positions.contains(&position) {
            stop_worker(location, *worker);
        }
    }
}

fn await_worker(location: &TokenLocation, mut worker: Child) -> io::Result<Output> {
    let forwarding = worker.stderr.take().map(forward_lines);
    let output = worker.wait_with_output();
    if let Some(forwarding) = forwarding
        && forwarding.join().is_err()
    {
        eprintln!("cymenixos: the messages of {location} ended early");
    }
    output
}

impl SecretDecryption {
    fn try_spawn_worker(
        &self,
        location: &TokenLocation,
        arguments: &[String],
        runtime_directory: &str,
    ) -> Result<Child, Error> {
        Command::new(&self.program)
            .arg0("cymenixos")
            .args(arguments)
            .envs(location_environment(location, runtime_directory))
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::piped())
            .process_group(0)
            .spawn()
            .map_err(|error| Error::Worker {
                location: location.to_string(),
                description: error.to_string(),
            })
    }

    fn try_ask_workers<T: Send>(
        &self,
        locations: &[TokenLocation],
        arguments: &dyn Fn(&TokenLocation) -> Vec<String>,
        answer: &(dyn Fn(usize, &TokenLocation, io::Result<Output>) -> T + Sync),
        decision: &dyn Fn(&[T]) -> RaceDecision,
        position: fn(&T) -> usize,
    ) -> Result<Vec<T>, Error> {
        let runtime_directory = try_read_runtime_directory()?;
        let mut workers = Vec::new();
        for location in locations {
            let arguments = arguments(location);
            workers.push(self.try_spawn_worker(location, &arguments, &runtime_directory)?);
        }
        let worker_groups: Vec<Pid> = workers.iter().map(Pid::from_child).collect();
        let worker_inputs: Vec<Option<ChildStdin>> = workers
            .iter_mut()
            .map(|worker| worker.stdin.take())
            .collect();
        let (sender, receiver) = mpsc::channel();
        let answers = std::thread::scope(|scope| {
            for (position, (worker, location)) in workers.into_iter().zip(locations).enumerate() {
                let worker_sender = sender.clone();
                scope.spawn(move || {
                    let output = await_worker(location, worker);
                    if worker_sender
                        .send(answer(position, location, output))
                        .is_err()
                    {
                        eprintln!("cymenixos: the answer of {location} arrived after the race");
                    }
                });
            }
            drop(sender);
            let mut answers = Vec::new();
            for latest_answer in &receiver {
                answers.push(latest_answer);
                if decision(&answers) == RaceDecision::Closed {
                    break;
                }
            }
            let finished_positions: Vec<usize> = answers.iter().map(position).collect();
            stop_silent_workers(locations, &worker_groups, &finished_positions);
            for silent_answer in &receiver {
                drop(silent_answer);
            }
            answers
        });
        drop(worker_inputs);
        Ok(answers)
    }
}

impl decryption::SecretDecryption for SecretDecryption {
    type Error = Error;
    type Session = TokenSession;

    fn try_read_locations(&self) -> Result<Vec<TokenLocation>, Self::Error> {
        try_read_locations(&try_read_runtime_directory()?)
    }

    fn try_release_cards(&self, locations: &[TokenLocation]) -> Result<(), Self::Error> {
        release_cards(locations, &try_read_runtime_directory()?);
        Ok(())
    }

    fn watch_input(&self) {
        watch_input();
    }

    fn try_ask_locations(
        &self,
        locations: &[TokenLocation],
        subject: &DecryptionSubject<'_>,
        decision: &dyn Fn(&[PlaintextOutcome]) -> RaceDecision,
    ) -> Result<Vec<PlaintextOutcome>, Self::Error> {
        let arguments = |location: &TokenLocation| {
            worker_arguments(subject.encrypted_files, location, subject.purpose)
        };
        let answer = |position: usize, location: &TokenLocation, output: io::Result<Output>| {
            PlaintextOutcome {
                position,
                answer: plaintext_answer(worker_plaintexts(location, output)),
            }
        };
        self.try_ask_workers(locations, &arguments, &answer, decision, |outcome| {
            outcome.position
        })
    }

    fn try_ask_recipients(
        &self,
        locations: &[TokenLocation],
        decision: &dyn Fn(&[LocationRecipients]) -> RaceDecision,
    ) -> Result<Vec<LocationRecipients>, Self::Error> {
        let arguments = |location: &TokenLocation| {
            ["card", "recipients", "--location", location.argument()]
                .map(str::to_owned)
                .to_vec()
        };
        self.try_ask_workers(
            locations,
            &arguments,
            &location_recipients,
            decision,
            |answer| answer.position,
        )
    }

    fn try_open_session(
        &self,
        location: &TokenLocation,
    ) -> Result<SessionOutcome<Self::Session>, Self::Error> {
        let variable = module_variable(location);
        let module = env::var(variable).map_err(|_| Error::VariableAbsence {
            variable: variable.to_owned(),
        })?;
        TokenSession::try_open(&module, location)
    }

    fn try_decrypt_with_identity(
        &self,
        identity_file: &str,
        encrypted_files: &[String],
    ) -> Result<Vec<Vec<u8>>, Self::Error> {
        try_decrypt_with_identity_file(encrypted_files, identity_file)
    }

    fn try_read_identity_recipients(
        &self,
        identity_file: &str,
    ) -> Result<Vec<CardRecipient>, Self::Error> {
        try_read_identity_recipients(identity_file)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_race_reaches_the_card_here_and_every_card_forwarded_to_this_session() {
        let runtime_directory = std::env::temp_dir().join(format!(
            "cymenixos-forwarded-locations-{}",
            std::process::id()
        ));
        let forwarded = runtime_directory.join(FORWARDED_DIRECTORY);
        let oro = forwarded.join("oro");
        let stale = forwarded.join("stale");
        let created = fs::create_dir_all(&oro).and_then(|()| fs::create_dir_all(&stale));
        assert!(created.is_ok());
        let listener = std::os::unix::net::UnixListener::bind(oro.join(FORWARDED_SOCKET));
        assert!(listener.is_ok());

        let locations = try_read_locations(&runtime_directory.to_string_lossy());

        let removed = fs::remove_dir_all(&runtime_directory);
        assert!(removed.is_ok());
        assert_eq!(
            locations,
            Ok(vec![
                TokenLocation::Here,
                TokenLocation::Machine {
                    name: "oro".to_owned()
                }
            ])
        );
    }

    #[test]
    fn the_text_of_a_worker_yields_every_plaintext_in_its_order() {
        let plaintexts = vec![b"first key".to_vec(), Vec::new(), vec![0, 255, 10]];
        let text = worker_text(&plaintexts);

        let parsed = maybe_plaintexts(text.as_bytes());

        assert_eq!(parsed, Some(plaintexts));
    }

    #[test]
    fn a_text_of_a_worker_with_a_character_beyond_hexadecimal_yields_nothing() {
        let text = b"0A0Z\n";

        let parsed = maybe_plaintexts(text);

        assert_eq!(parsed, None);
    }

    #[test]
    fn the_runtime_directory_of_the_session_wins() {
        let maybe_runtime_directory = Some("/run/user/1000".to_owned());
        let maybe_account = Some("1001".to_owned());

        let directory = maybe_session_directory(maybe_runtime_directory, maybe_account);

        assert_eq!(directory, Some("/run/user/1000".to_owned()));
    }

    #[test]
    fn under_sudo_the_runtime_directory_is_that_of_the_account() {
        let maybe_account = Some("1000".to_owned());

        let directory = maybe_session_directory(None, maybe_account);

        assert_eq!(directory, Some("/run/user/1000".to_owned()));
    }

    #[test]
    fn a_forwarded_card_that_nobody_serves_makes_no_location_of_the_race() {
        let runtime = env::temp_dir().join(format!("cymenixos-locations-{}", std::process::id()));
        let live = runtime.join("p11-kit-remote/nani");
        let stale = runtime.join("p11-kit-remote/oro");
        let creation = fs::create_dir_all(&live).and_then(|()| fs::create_dir_all(&stale));
        let listener = std::os::unix::net::UnixListener::bind(live.join("pkcs11"));
        let abandoned = std::os::unix::net::UnixListener::bind(stale.join("pkcs11"));
        drop(abandoned);

        let locations = try_read_locations(&runtime.display().to_string());

        drop(listener);
        let removal = fs::remove_dir_all(&runtime);
        assert!(creation.is_ok());
        assert!(removal.is_ok());
        assert_eq!(
            locations,
            Ok(vec![
                TokenLocation::Here,
                TokenLocation::Machine {
                    name: "nani".to_owned()
                }
            ])
        );
    }

    #[test]
    fn the_lines_of_a_worker_yield_the_serial_and_the_recipient_of_every_card() {
        let card_recipients = vec![
            CardRecipient {
                serial: "14700001".to_owned(),
                recipient: "age1yubikey1first".to_owned(),
            },
            CardRecipient {
                serial: "14700002".to_owned(),
                recipient: "age1yubikey1second".to_owned(),
            },
        ];

        let text = recipient_lines(&card_recipients);

        assert_eq!(
            text,
            "14700001 age1yubikey1first\n14700002 age1yubikey1second\n"
        );
        assert_eq!(super::card_recipients(&text), card_recipients);
    }

    #[test]
    fn a_worker_without_lines_names_no_recipient() {
        assert_eq!(super::card_recipients(""), Vec::new());
    }

    #[test]
    fn every_worker_receives_the_purpose_of_the_race() {
        let encrypted_files = [
            "/nix/store/0123456789abcdefghijklmnopqrstuv-secret_name.age".to_owned(),
            "/nix/store/0123456789abcdefghijklmnopqrstuv-passphrase.age".to_owned(),
        ];
        let location = TokenLocation::Machine {
            name: "nani".to_owned(),
        };

        let arguments = worker_arguments(&encrypted_files, &location, "the sealed keys of oro");

        assert_eq!(
            arguments,
            vec![
                "card",
                "decryption",
                "/nix/store/0123456789abcdefghijklmnopqrstuv-secret_name.age",
                "/nix/store/0123456789abcdefghijklmnopqrstuv-passphrase.age",
                "--location",
                "nani",
                "--purpose",
                "the sealed keys of oro",
            ]
        );
    }
}
