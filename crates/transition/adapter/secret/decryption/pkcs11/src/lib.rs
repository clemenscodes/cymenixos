pub mod card_key;
pub mod card_release;
pub mod decryption_reach;
pub mod error;
pub mod key_agreement;
pub mod location_recipients;
pub mod parts;
pub mod pin_answer;
pub mod pin_tries;
pub mod piv_stanza;
pub mod race_decision;
pub mod sealed_document;
pub mod token_agreement;
pub mod token_identity;
pub mod token_location;
pub mod token_probe;
pub mod token_session;
pub mod touch_announcement;
pub mod worker_outcome;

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
use transition_application::port::card_notice::CardNotice;
use transition_application::port::secret::decryption;
use transition_application::port::secret::decryption::card_recipient::CardRecipient;
use transition_application::port::secret::decryption::decryption_request::DecryptionRequest;
use transition_application::port::secret::decryption::recipient_need::RecipientNeed;
use transition_application::port::source::passphrase::PassphraseSource;

use card_release::AgentOwner;
use decryption_reach::DecryptionReach;
use error::Error;
use key_agreement::KeyAgreement;
use location_recipients::LocationRecipients;
use parts::SecretDecryptionParts;
use race_decision::RaceDecision;
use sealed_document::SealedDocument;
use token_agreement::TokenAgreement;
use token_identity::TokenIdentity;
use token_location::TokenLocation;
use token_probe::TokenProbe;
use token_session::TokenSession;
use token_session::parts::TokenSessionParts;
use worker_outcome::WorkerOutcome;

const RUNTIME_VARIABLE: &str = "XDG_RUNTIME_DIR";
const ACCOUNT_VARIABLE: &str = "SUDO_UID";
const GROUP_VARIABLE: &str = "SUDO_GID";
const FORWARDED_DIRECTORY: &str = "p11-kit-remote";
const FORWARDED_SOCKET: &str = "pkcs11";
const CARD_POLL: std::time::Duration = std::time::Duration::from_secs(1);

pub struct SecretDecryption<P, N> {
    reach: DecryptionReach,
    passphrase_source: P,
    card_notice: N,
}

impl<P, N> From<SecretDecryptionParts<P, N>> for SecretDecryption<P, N> {
    fn from(parts: SecretDecryptionParts<P, N>) -> Self {
        let SecretDecryptionParts {
            reach,
            passphrase_source,
            card_notice,
        } = parts;
        Self {
            reach,
            passphrase_source,
            card_notice,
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
        let agent_socket = location.agent_socket(runtime_directory);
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

fn location_names(locations: &[TokenLocation]) -> Vec<String> {
    locations.iter().map(ToString::to_string).collect()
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

#[must_use]
pub fn maybe_winner(outcomes: &[WorkerOutcome]) -> Option<&WorkerOutcome> {
    outcomes.iter().find(|outcome| outcome.plaintexts.is_ok())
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

#[must_use]
pub fn waiting_line(locations: &[TokenLocation]) -> String {
    let names: Vec<String> = locations
        .iter()
        .map(|location| match location {
            TokenLocation::Here => "here".to_owned(),
            TokenLocation::Machine { name } => format!("in {name}"),
        })
        .collect();
    format!("cymenixos: waiting for a card {}", names.join(", "))
}

pub fn gathered_recipients(
    receiver: &mpsc::Receiver<LocationRecipients>,
    location_count: usize,
    need: &dyn Fn(&[CardRecipient]) -> RecipientNeed,
    stop_location: &mut dyn FnMut(usize),
) -> Vec<CardRecipient> {
    let mut gathered: Vec<CardRecipient> = Vec::new();
    let mut answered_positions = Vec::new();
    while need(&gathered) == RecipientNeed::Open && answered_positions.len() < location_count {
        let Ok(location_recipients) = receiver.recv() else {
            break;
        };
        answered_positions.push(location_recipients.position);
        for card_recipient in location_recipients.recipients {
            if !gathered.contains(&card_recipient) {
                gathered.push(card_recipient);
            }
        }
    }
    for position in 0..location_count {
        if !answered_positions.contains(&position) {
            stop_location(position);
        }
    }
    gathered
}

fn location_recipients(
    location: &TokenLocation,
    position: usize,
    worker: Child,
) -> LocationRecipients {
    let mut worker = worker;
    let forwarding = worker.stderr.take().map(forward_lines);
    let output = worker.wait_with_output();
    if let Some(forwarding) = forwarding
        && forwarding.join().is_err()
    {
        eprintln!("cymenixos: the messages of {location} ended early");
    }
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

fn try_gather_card_recipients(
    program: &str,
    need: &dyn Fn(&[CardRecipient]) -> RecipientNeed,
) -> Result<Vec<CardRecipient>, Error> {
    let runtime_directory = try_read_runtime_directory()?;
    let locations = try_read_locations(&runtime_directory)?;
    if need(&[]) == RecipientNeed::Satisfied {
        return Ok(Vec::new());
    }
    release_cards(&locations, &runtime_directory);
    let waiting_text = waiting_line(&locations);
    eprintln!("{waiting_text}");
    let mut workers: Vec<Child> = Vec::new();
    for location in &locations {
        let worker = Command::new(program)
            .arg0("cymenixos")
            .args(["card", "recipients", "--location", location.argument()])
            .envs(location.environment(&runtime_directory))
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::piped())
            .process_group(0)
            .spawn()
            .map_err(|error| Error::Worker {
                location: location.to_string(),
                description: error.to_string(),
            })?;
        workers.push(worker);
    }
    let worker_groups: Vec<Pid> = workers.iter().map(Pid::from_child).collect();
    let worker_inputs: Vec<Option<ChildStdin>> = workers
        .iter_mut()
        .map(|worker| worker.stdin.take())
        .collect();
    let (sender, receiver) = mpsc::channel();
    let gathered = std::thread::scope(|scope| {
        for (position, (worker, location)) in workers.into_iter().zip(&locations).enumerate() {
            let sender = sender.clone();
            scope.spawn(move || {
                let recipients = location_recipients(location, position, worker);
                if sender.send(recipients).is_err() {
                    eprintln!("cymenixos: the recipients of {location} arrived after the race");
                }
            });
        }
        drop(sender);
        let mut stop_location = |position: usize| {
            let Some(location) = locations.get(position) else {
                return;
            };
            if let Some(worker) = worker_groups.get(position) {
                stop_worker(location, *worker);
            }
        };
        gathered_recipients(&receiver, locations.len(), need, &mut stop_location)
    });
    drop(worker_inputs);
    Ok(gathered)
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

const DIGEST_LENGTH: usize = 32;

fn file_name(path: &str) -> &str {
    let name = path.rsplit('/').next().unwrap_or(path);
    match name.split_at_checked(DIGEST_LENGTH) {
        Some((digest, rest))
            if rest.starts_with('-')
                && digest
                    .bytes()
                    .all(|byte| byte.is_ascii_lowercase() || byte.is_ascii_digit()) =>
        {
            &rest[1..]
        }
        Some(_) | None => name,
    }
}

#[must_use]
pub fn readable_subject(encrypted_files: &[String]) -> String {
    let names: Vec<&str> = encrypted_files.iter().map(|path| file_name(path)).collect();
    names.join(", ")
}

fn purpose_text(request: &DecryptionRequest) -> String {
    match &request.purpose {
        Some(purpose) => purpose.clone(),
        None => readable_subject(&request.encrypted_files),
    }
}

fn race_line(locations: &[TokenLocation], purpose: &str) -> String {
    let names = location_names(locations).join(", ");
    format!("cymenixos: PIV of {names} race for {purpose}")
}

#[must_use]
pub fn touch_notice_text(purpose: &str, card_lines: &str) -> String {
    format!(
        "Touch a blinking card to decrypt {purpose}.\n\n{card_lines}\n\nAny other blinking card \
         stops by itself after its timeout. You don't need to touch it."
    )
}

#[must_use]
pub fn card_lines(slot_text: &str, serial_text: &str) -> String {
    format!("Applet: PIV\nSlot: {slot_text}, age key\nCards: {serial_text}")
}

fn decryption_line(location: &TokenLocation, purpose: &str) -> String {
    format!("cymenixos: {location} decrypted {purpose}")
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

pub fn try_take_first_plaintexts(
    receiver: &mpsc::Receiver<Result<Vec<Vec<u8>>, Error>>,
    token_count: usize,
) -> Result<Vec<Vec<u8>>, Error> {
    let mut maybe_error = None;
    for outcome in receiver.iter().take(token_count) {
        match outcome {
            Ok(plaintexts) => return Ok(plaintexts),
            Err(error) => maybe_error = Some(error),
        }
    }
    Err(maybe_error.unwrap_or_else(|| Error::Token {
        location: "the race of the cards".to_owned(),
        description: "no card answered".to_owned(),
    }))
}

pub fn watch_input() {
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

impl<P: PassphraseSource, N: CardNotice> SecretDecryption<P, N> {
    fn try_wait_session<'source>(
        &'source self,
        module: &'source str,
        location: &'source TokenLocation,
        subject: &'source str,
    ) -> Result<TokenSession<'source, P>, Error> {
        let mut announcement = RaceDecision::Open;
        loop {
            let parts = TokenSessionParts {
                module,
                location,
                subject,
                passphrase_source: &self.passphrase_source,
            };
            match TokenSession::try_from(parts) {
                Err(Error::TokenAbsence { cause, .. }) => {
                    if announcement == RaceDecision::Open {
                        announcement = RaceDecision::Closed;
                        eprintln!("cymenixos: {location}: waiting for a card ({cause})");
                    }
                    std::thread::sleep(CARD_POLL);
                }
                outcome => return outcome,
            }
        }
    }

    fn try_read_token_recipients(
        &self,
        location: &TokenLocation,
    ) -> Result<Vec<CardRecipient>, Error> {
        let variable = location.module_variable();
        let module = env::var(variable).map_err(|_| Error::VariableAbsence {
            variable: variable.to_owned(),
        })?;
        let session = self.try_wait_session(&module, location, "the recipients of its keys")?;
        session.try_read_card_recipients()
    }

    fn try_decrypt_with_token(
        &self,
        location: &TokenLocation,
        encrypted_files: &[String],
        purpose: &str,
    ) -> Result<Vec<Vec<u8>>, Error> {
        let variable = location.module_variable();
        let module = env::var(variable).map_err(|_| Error::VariableAbsence {
            variable: variable.to_owned(),
        })?;
        let session = self.try_wait_session(&module, location, purpose)?;
        let probe = TokenProbe::from(&session);
        for encrypted_file in encrypted_files {
            let identity = TokenIdentity::from(&probe);
            let identities = [&identity as &dyn Identity];
            try_open_document(encrypted_file, &identities)?;
        }
        let tokens = probe.tokens();
        if tokens.is_empty() {
            let subject = readable_subject(encrypted_files);
            return Err(Error::Token {
                location: location.to_string(),
                description: format!("no key of {subject}"),
            });
        }
        let serial_text = session.try_serial_text(&tokens)?;
        let card_lines = card_lines(&probe.slot_text(), &serial_text);
        let login_sessions = session.try_log_in_tokens(&tokens, &card_lines)?;
        self.card_notice
            .show(&touch_notice_text(purpose, &card_lines));
        let (sender, receiver) = mpsc::channel();
        for token in &tokens {
            let parts = session.try_agreement_parts(*token)?;
            let files = encrypted_files.to_vec();
            let token_sender = sender.clone();
            std::thread::spawn(move || {
                let agreement = TokenAgreement::from(parts);
                let outcome = try_decrypt_files(&agreement, &files);
                if token_sender.send(outcome).is_err() {
                    eprintln!("cymenixos: a card answered after the race");
                }
            });
        }
        drop(sender);
        let plaintexts = try_take_first_plaintexts(&receiver, tokens.len());
        self.card_notice.close();
        drop(login_sessions);
        plaintexts
    }
}

fn try_race(
    program: &str,
    encrypted_files: &[String],
    purpose: &str,
) -> Result<Vec<Vec<u8>>, Error> {
    let runtime_directory = try_read_runtime_directory()?;
    let locations = try_read_locations(&runtime_directory)?;
    let race_text = race_line(&locations, purpose);
    eprintln!("{race_text}");
    release_cards(&locations, &runtime_directory);
    let mut workers: Vec<Child> = Vec::new();
    for location in &locations {
        let environment = location.environment(&runtime_directory);
        let arguments = worker_arguments(encrypted_files, location, purpose);
        let worker = Command::new(program)
            .arg0("cymenixos")
            .args(arguments)
            .envs(environment)
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::piped())
            .process_group(0)
            .spawn()
            .map_err(|error| Error::Worker {
                location: location.to_string(),
                description: error.to_string(),
            })?;
        workers.push(worker);
    }
    let worker_groups: Vec<Pid> = workers.iter().map(Pid::from_child).collect();
    let worker_inputs: Vec<Option<ChildStdin>> = workers
        .iter_mut()
        .map(|worker| worker.stdin.take())
        .collect();
    let race_outcome = race_outcomes(&locations, workers, &worker_groups);
    drop(worker_inputs);
    let outcomes = race_outcome?;
    let refusal = Error::Refusal {
        path: purpose.to_owned(),
        locations: location_names(&locations),
    };
    let Some(winner) = maybe_winner(&outcomes) else {
        return Err(refusal);
    };
    let Some(location) = locations.get(winner.position) else {
        return Err(refusal);
    };
    let decryption_text = decryption_line(location, purpose);
    eprintln!("{decryption_text}");
    winner.plaintexts.clone()
}

fn race_outcomes(
    locations: &[TokenLocation],
    workers: Vec<Child>,
    worker_groups: &[Pid],
) -> Result<Vec<WorkerOutcome>, Error> {
    let (sender, receiver) = mpsc::channel();
    let mut outcomes = Vec::new();
    std::thread::scope(|scope| {
        let mut handles = Vec::new();
        for (position, (worker, location)) in workers.into_iter().zip(locations).enumerate() {
            let sender = sender.clone();
            let handle = scope.spawn(move || {
                let mut worker = worker;
                let forwarding = worker.stderr.take().map(forward_lines);
                let output = worker.wait_with_output();
                if let Some(forwarding) = forwarding
                    && forwarding.join().is_err()
                {
                    eprintln!("cymenixos: the messages of {location} ended early");
                }
                let plaintexts = worker_plaintexts(location, output);
                let outcome = WorkerOutcome {
                    position,
                    plaintexts,
                };
                sender.send(outcome).map_err(|error| Error::Worker {
                    location: location.to_string(),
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
                for (position, (location, worker)) in
                    locations.iter().zip(worker_groups).enumerate()
                {
                    if !finished.contains(&position) {
                        stop_worker(location, *worker);
                    }
                }
            }
        }
        for handle in handles {
            match handle.join() {
                Ok(outcome) => outcome?,
                Err(_) => {
                    return Err(Error::Worker {
                        location: "the race".to_owned(),
                        description: "thread panicked".to_owned(),
                    });
                }
            }
        }
        Ok(())
    })?;
    Ok(outcomes)
}

impl<P: PassphraseSource, N: CardNotice> decryption::SecretDecryption for SecretDecryption<P, N> {
    type Error = Error;

    fn try_decrypt_secrets(
        &self,
        request: &DecryptionRequest,
    ) -> Result<Vec<Vec<u8>>, Self::Error> {
        let encrypted_files = &request.encrypted_files;
        let purpose = purpose_text(request);
        let plaintexts = match &self.reach {
            DecryptionReach::Race { program } => try_race(program, encrypted_files, &purpose)?,
            DecryptionReach::Location { location } => {
                watch_input();
                self.try_decrypt_with_token(location, encrypted_files, &purpose)?
            }
            DecryptionReach::Identity { identity_file } => {
                try_decrypt_with_identity_file(encrypted_files, identity_file)?
            }
        };
        if plaintexts.len() != encrypted_files.len() {
            let description = format!(
                "{} plaintexts for {} files",
                plaintexts.len(),
                encrypted_files.len()
            );
            return Err(decryption_error(&purpose, &description));
        }
        Ok(plaintexts)
    }

    fn try_read_card_recipients(
        &self,
        need: &dyn Fn(&[CardRecipient]) -> RecipientNeed,
    ) -> Result<Vec<CardRecipient>, Self::Error> {
        match &self.reach {
            DecryptionReach::Race { program } => try_gather_card_recipients(program, need),
            DecryptionReach::Location { location } => {
                watch_input();
                self.try_read_token_recipients(location)
            }
            DecryptionReach::Identity { identity_file } => {
                try_read_identity_recipients(identity_file)
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use transition_application::card::access::answered_need;

    fn outcome_factory(position: usize, plaintext: Result<&str, &str>) -> WorkerOutcome {
        WorkerOutcome {
            position,
            plaintexts: plaintext
                .map(|text| vec![text.as_bytes().to_vec()])
                .map_err(|description| Error::Worker {
                    location: "the card here".to_owned(),
                    description: description.to_owned(),
                }),
        }
    }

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
    fn the_window_of_a_touch_names_the_purpose_the_applet_the_slot_and_the_cards() {
        let lines = card_lines("82", "31861924, 31631244");

        let text = touch_notice_text("passphrase.age", &lines);

        assert_eq!(
            text,
            "Touch a blinking card to decrypt passphrase.age.\n\nApplet: PIV\nSlot: 82, age \
             key\nCards: 31861924, 31631244\n\nAny other blinking card stops by itself after its \
             timeout. You don't need to touch it."
        );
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

    fn recipient_factory(serial: &str) -> CardRecipient {
        CardRecipient {
            serial: serial.to_owned(),
            recipient: format!("age1yubikey1{serial}"),
        }
    }

    fn two_cards_need(card_recipients: &[CardRecipient]) -> RecipientNeed {
        if card_recipients.len() >= 2 {
            RecipientNeed::Satisfied
        } else {
            RecipientNeed::Open
        }
    }

    #[test]
    fn a_location_that_never_answers_delays_nothing_once_another_card_answered() {
        let (sender, receiver) = mpsc::channel();
        let answer = LocationRecipients {
            position: 0,
            recipients: vec![recipient_factory("15580510")],
        };
        let delivery = sender.send(answer);
        let mut stopped_positions = Vec::new();

        let gathered = gathered_recipients(&receiver, 2, &answered_need, &mut |position| {
            stopped_positions.push(position);
        });

        assert!(delivery.is_ok());
        assert_eq!(gathered, vec![recipient_factory("15580510")]);
        assert_eq!(stopped_positions, vec![1]);
        drop(sender);
    }

    #[test]
    fn a_card_that_answers_late_joins_the_gathering() {
        let (sender, receiver) = mpsc::channel();
        let deliveries = [
            sender.send(LocationRecipients {
                position: 1,
                recipients: Vec::new(),
            }),
            sender.send(LocationRecipients {
                position: 0,
                recipients: vec![recipient_factory("15580510")],
            }),
            sender.send(LocationRecipients {
                position: 2,
                recipients: vec![recipient_factory("17204853")],
            }),
        ];
        let mut stopped_positions = Vec::new();

        let gathered = gathered_recipients(&receiver, 3, &two_cards_need, &mut |position| {
            stopped_positions.push(position);
        });

        assert!(deliveries.iter().all(Result::is_ok));
        assert_eq!(
            gathered,
            vec![recipient_factory("15580510"), recipient_factory("17204853")]
        );
        assert_eq!(stopped_positions, Vec::<usize>::new());
        drop(sender);
    }

    #[test]
    fn the_race_names_once_every_location_it_waits_on() {
        let locations = vec![
            TokenLocation::Here,
            TokenLocation::from("nani"),
            TokenLocation::from("oro"),
        ];

        let line = waiting_line(&locations);

        assert_eq!(line, "cymenixos: waiting for a card here, in nani, in oro");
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
    fn a_card_of_a_location_that_is_never_touched_delays_nothing_once_another_card_decrypted() {
        let (sender, receiver) = mpsc::channel();
        let delivery = sender.send(Ok(vec![b"secret".to_vec()]));

        let plaintexts = try_take_first_plaintexts(&receiver, 2);

        assert!(delivery.is_ok());
        assert_eq!(plaintexts, Ok(vec![b"secret".to_vec()]));
        drop(sender);
    }

    #[test]
    fn a_card_that_answers_after_a_failed_card_still_wins() {
        let (sender, receiver) = mpsc::channel();
        let refusal = Error::Pin {
            location: "the card here".to_owned(),
            description: "PIN refused".to_owned(),
        };
        let deliveries = [
            sender.send(Err(refusal)),
            sender.send(Ok(vec![b"secret".to_vec()])),
        ];

        let plaintexts = try_take_first_plaintexts(&receiver, 2);

        assert!(deliveries.iter().all(Result::is_ok));
        assert_eq!(plaintexts, Ok(vec![b"secret".to_vec()]));
    }

    #[test]
    fn a_race_whose_every_card_failed_names_the_error() {
        let (sender, receiver) = mpsc::channel();
        let refusal = Error::Pin {
            location: "the card here".to_owned(),
            description: "PIN refused".to_owned(),
        };
        let delivery = sender.send(Err(refusal.clone()));
        drop(sender);

        let plaintexts = try_take_first_plaintexts(&receiver, 2);

        assert!(delivery.is_ok());
        assert_eq!(plaintexts, Err(refusal));
    }

    #[test]
    fn a_missing_token_reads_as_its_own_error_with_the_former_text() {
        let error = Error::TokenAbsence {
            location: "the card in nani".to_owned(),
            cause: "no token".to_owned(),
        };

        assert_eq!(error.to_string(), "pkcs11: the card in nani: no token");
    }

    fn request_factory(purpose: Option<&str>) -> DecryptionRequest {
        DecryptionRequest {
            purpose: purpose.map(str::to_owned),
            encrypted_files: vec![
                "/nix/store/0123456789abcdefghijklmnopqrstuv-secret_name.age".to_owned(),
                "/nix/store/0123456789abcdefghijklmnopqrstuv-passphrase.age".to_owned(),
            ],
        }
    }

    #[test]
    fn the_race_names_its_purpose_and_never_a_file() {
        let request = request_factory(Some("the passphrase of the disks of oro"));
        let locations = [
            TokenLocation::Here,
            TokenLocation::Machine {
                name: "nani".to_owned(),
            },
        ];

        let line = race_line(&locations, &purpose_text(&request));

        assert_eq!(
            line,
            "cymenixos: PIV of the card here, the card in nani race for the passphrase of the \
             disks of oro"
        );
    }

    #[test]
    fn a_decryption_is_reported_once_by_its_purpose() {
        let request = request_factory(Some("the sealed keys of oro"));

        let line = decryption_line(&TokenLocation::Here, &purpose_text(&request));

        assert_eq!(
            line,
            "cymenixos: the card here decrypted the sealed keys of oro"
        );
    }

    #[test]
    fn a_request_without_a_purpose_names_its_file_without_the_store() {
        let request = DecryptionRequest {
            purpose: None,
            encrypted_files: vec![
                "/nix/store/0123456789abcdefghijklmnopqrstuv-passphrase.age".to_owned(),
            ],
        };

        let purpose = purpose_text(&request);

        assert_eq!(purpose, "passphrase.age");
    }

    #[test]
    fn every_worker_receives_the_purpose_of_the_race() {
        let request = request_factory(Some("the sealed keys of oro"));
        let location = TokenLocation::Machine {
            name: "nani".to_owned(),
        };

        let arguments = worker_arguments(
            &request.encrypted_files,
            &location,
            "the sealed keys of oro",
        );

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

    #[test]
    fn a_message_names_a_file_without_its_directory_and_without_the_digest_of_the_store() {
        let encrypted_files = vec![
            "/nix/store/0123456789abcdefghijklmnopqrstuv-passphrase.age".to_owned(),
            "/home/owner/oro/secrets/wifi.age".to_owned(),
        ];

        assert_eq!(
            readable_subject(&encrypted_files),
            "passphrase.age, wifi.age"
        );
    }
}
