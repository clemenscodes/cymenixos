pub mod assertion_outcome;
pub mod card_place;
pub mod card_reach;
pub mod child_registry;
pub mod device_outcome;
pub mod parts;
pub mod place_outcome;
pub mod race_decision;

use core::fmt;
use std::env;
use std::fs;
use std::io;
use std::io::IsTerminal as _;
use std::io::Read as _;
use std::io::Write as _;
use std::os::unix::fs::FileTypeExt as _;
use std::path::Path;
use std::process::Child;
use std::process::ChildStdin;
use std::process::Command;
use std::process::Output;
use std::process::Stdio;
use std::sync::mpsc;

use rustix::process::Signal;
use rustix::process::kill_current_process_group;
use transition_application::port::card_reader;
use transition_application::port::card_reader::CardChallenge;
use transition_application::port::card_reader::CardGathering;
use transition_application::port::card_reader::CredentialAbsence;
use transition_application::port::source::passphrase::PassphraseSource;

use assertion_outcome::AssertionOutcome;
use card_place::CardPlace;
use card_reach::CardReach;
use child_registry::ChildRegistry;
use device_outcome::DeviceOutcome;
use parts::CardReaderParts;
use place_outcome::PlaceOutcome;
use race_decision::RaceDecision;

const CLIENT_DATA_HASH: &str = "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
const USER_NAME: &str = "owner";
const USER_IDENTIFIER: &str = "b3duZXI=";
const ASSERTION_LINES: usize = 6;
const CREDENTIAL_ABSENCE_ERROR: &str = "FIDO_ERR_NO_CREDENTIALS";
const PIN_PROMPT: &str = "Enter PIN";
const TERMINAL_PATH: &str = "/dev/tty";
const RUNTIME_VARIABLE: &str = "XDG_RUNTIME_DIR";
const SECRET_PREFIX: &str = "cymenixos: secret ";
const FORWARDED_SOCKETS: [&str; 2] = ["gnupg-remote/S.gpg-agent", "p11-kit-remote/pkcs11"];
const SHELL_WORD_CHARACTERS: &str = "+/=._:-@";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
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

pub struct CardReader<P> {
    reach: CardReach,
    passphrase_source: P,
    children: ChildRegistry,
}

impl<P> From<CardReaderParts<P>> for CardReader<P> {
    fn from(parts: CardReaderParts<P>) -> Self {
        let CardReaderParts {
            reach,
            passphrase_source,
        } = parts;
        Self {
            reach,
            passphrase_source,
            children: ChildRegistry::default(),
        }
    }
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
    eprintln!("{text}");
}

pub fn secrets(answer: &str) -> Vec<String> {
    answer
        .lines()
        .skip(ASSERTION_LINES - 1)
        .step_by(ASSERTION_LINES)
        .map(str::to_owned)
        .collect()
}

#[must_use]
pub fn reported_secrets(report: &str) -> Vec<String> {
    report
        .lines()
        .filter_map(|line| line.strip_prefix(SECRET_PREFIX))
        .map(str::to_owned)
        .collect()
}

pub fn try_check_shell_word(word: &str) -> Result<(), Error> {
    let foreign = word.chars().find(|character| {
        !character.is_ascii_alphanumeric() && !SHELL_WORD_CHARACTERS.contains(*character)
    });
    match foreign {
        None if !word.is_empty() => Ok(()),
        None => Err(program_error("ssh", &"an empty word reaches no machine")),
        Some(character) => Err(program_error(
            "ssh",
            &format!("{word} contains {character:?}, which reaches no machine unquoted"),
        )),
    }
}

#[must_use]
pub fn card_request_words(request: &CardRequest<'_>) -> Vec<String> {
    let mut words = vec!["cymenixos".to_owned(), "card".to_owned()];
    match request {
        CardRequest::Credential { relying_party } => {
            words.extend(["credential".to_owned(), "--relying-party".to_owned()]);
            words.push((*relying_party).to_owned());
        }
        CardRequest::Secret {
            challenge,
            absence,
            gathering,
        } => {
            words.extend(["secret".to_owned(), "--relying-party".to_owned()]);
            words.push(challenge.relying_party.clone());
            words.push("--salt".to_owned());
            words.push(challenge.salt.clone());
            match absence {
                CredentialAbsence::Omission => {}
                CredentialAbsence::Creation => words.push("--creation".to_owned()),
            }
            match gathering {
                CardGathering::Race => {}
                CardGathering::Collection => words.push("--collection".to_owned()),
            }
        }
    }
    words
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum CardRequest<'request> {
    Credential {
        relying_party: &'request str,
    },
    Secret {
        challenge: &'request CardChallenge,
        absence: CredentialAbsence,
        gathering: CardGathering,
    },
}

impl CardRequest<'_> {
    #[must_use]
    pub const fn gathering(&self) -> CardGathering {
        match self {
            Self::Credential { .. } => CardGathering::Collection,
            Self::Secret { gathering, .. } => *gathering,
        }
    }
}

fn try_read_machines(runtime_directory: &Path) -> Result<Vec<String>, Error> {
    let mut machines = Vec::new();
    for socket_path in FORWARDED_SOCKETS {
        let Some((directory_name, socket_name)) = socket_path.split_once('/') else {
            continue;
        };
        let directory = runtime_directory.join(directory_name);
        let entries = match fs::read_dir(&directory) {
            Ok(entries) => entries,
            Err(error) if error.kind() == io::ErrorKind::NotFound => continue,
            Err(error) => {
                let description = format!("{}: {error}", directory.display());
                return Err(program_error("ssh", &description));
            }
        };
        for entry in entries {
            let entry = entry.map_err(|error| program_error("ssh", &error))?;
            let socket = entry.path().join(socket_name);
            let metadata = match fs::metadata(&socket) {
                Ok(metadata) => metadata,
                Err(error) if error.kind() == io::ErrorKind::NotFound => continue,
                Err(error) => {
                    let description = format!("{}: {error}", socket.display());
                    return Err(program_error("ssh", &description));
                }
            };
            let name = entry.file_name().to_string_lossy().into_owned();
            if metadata.file_type().is_socket() && !machines.contains(&name) {
                machines.push(name);
            }
        }
    }
    machines.sort();
    Ok(machines)
}

fn try_read_places() -> Result<Vec<CardPlace>, Error> {
    let mut places = vec![CardPlace::Here];
    let runtime_directory = match env::var(RUNTIME_VARIABLE) {
        Ok(directory) => directory,
        Err(env::VarError::NotPresent) => return Ok(places),
        Err(error) => return Err(program_error(RUNTIME_VARIABLE, &error)),
    };
    let machines = try_read_machines(Path::new(&runtime_directory))?;
    places.extend(machines.into_iter().map(|name| CardPlace::Machine { name }));
    Ok(places)
}

#[must_use]
pub fn maybe_winner(outcomes: &[PlaceOutcome]) -> Option<&PlaceOutcome> {
    outcomes.iter().find(|outcome| {
        outcome
            .secrets
            .as_ref()
            .is_ok_and(|secrets| !secrets.is_empty())
    })
}

#[must_use]
pub fn collected_secrets(outcomes: &[PlaceOutcome]) -> Vec<String> {
    let mut ordered_outcomes: Vec<&PlaceOutcome> = outcomes.iter().collect();
    ordered_outcomes.sort_by_key(|outcome| outcome.position);
    let mut collection = Vec::new();
    for outcome in ordered_outcomes {
        let Ok(secrets) = &outcome.secrets else {
            continue;
        };
        for secret in secrets {
            if !collection.contains(secret) {
                collection.push(secret.clone());
            }
        }
    }
    collection
}

#[must_use]
pub fn device_secrets(outcomes: &[DeviceOutcome]) -> Vec<String> {
    let mut collection = Vec::new();
    for outcome in outcomes {
        let Ok(AssertionOutcome::Secrets { secrets }) = &outcome.assertion else {
            continue;
        };
        for secret in secrets {
            if !collection.contains(secret) {
                collection.push(secret.clone());
            }
        }
    }
    collection
}

#[must_use]
pub fn answer_presence(outcomes: &[DeviceOutcome]) -> bool {
    outcomes.iter().any(|outcome| {
        matches!(
            &outcome.assertion,
            Ok(AssertionOutcome::Secrets { secrets }) if !secrets.is_empty()
        )
    })
}

fn watch_input() {
    if io::stdin().is_terminal() {
        return;
    }
    std::thread::spawn(|| {
        let mut input = Vec::new();
        let reading = io::stdin().read_to_end(&mut input);
        if let Err(error) = reading {
            eprintln!("cymenixos: standard input: {error}");
        }
        if let Err(error) = kill_current_process_group(Signal::TERM) {
            eprintln!("cymenixos: process group not stopped: {error}");
        }
    });
}

fn terminal_presence() -> bool {
    fs::OpenOptions::new()
        .read(true)
        .write(true)
        .open(TERMINAL_PATH)
        .is_ok()
}

fn remote_command(machine: &str, words: &[String]) -> Command {
    let mut command = Command::new("ssh");
    command
        .args(["-o", "BatchMode=yes", "-o", "ConnectTimeout=5"])
        .args(["-o", "ServerAliveInterval=5", "-o", "ServerAliveCountMax=6"])
        .arg("--")
        .arg(machine)
        .args(words);
    command
}

fn place_report(
    place: &CardPlace,
    request: CardRequest<'_>,
    output: io::Result<Output>,
) -> Result<Vec<String>, Error> {
    let program = format!("ssh {place}");
    let output = output.map_err(|error| program_error(&program, &error))?;
    if !output.status.success() {
        return Err(program_error(&program, &output.status));
    }
    match request {
        CardRequest::Credential { relying_party } => Ok(vec![relying_party.to_owned()]),
        CardRequest::Secret { .. } => {
            let report = String::from_utf8_lossy(&output.stdout);
            Ok(reported_secrets(&report))
        }
    }
}

impl<P: PassphraseSource + Sync> CardReader<P> {
    fn try_run(&self, program: &str, arguments: &[&str], input: &str) -> Result<String, Error> {
        let mut child = Command::new(program)
            .args(arguments)
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::inherit())
            .spawn()
            .map_err(|error| program_error(program, &error))?;
        let pid = self.children.insert(&child);
        if let Some(mut stdin) = child.stdin.take() {
            stdin
                .write_all(input.as_bytes())
                .map_err(|error| program_error(program, &error))?;
        }
        let output = child.wait_with_output();
        self.children.remove(pid);
        let output = output.map_err(|error| program_error(program, &error))?;
        if !output.status.success() {
            return Err(program_error(program, &output.status));
        }
        Ok(String::from_utf8_lossy(&output.stdout).into_owned())
    }

    fn try_run_with_pin(
        &self,
        program: &str,
        arguments: &[&str],
        input: &str,
        prompt: &str,
    ) -> Result<String, Error> {
        let mut child = Command::new(program)
            .args(arguments)
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::piped())
            .spawn()
            .map_err(|error| program_error(program, &error))?;
        let pid = self.children.insert(&child);
        let exchange = self.try_exchange_pin(&mut child, program, input, prompt);
        let output = child.wait_with_output();
        self.children.remove(pid);
        let remainder = exchange?;
        let output = output.map_err(|error| program_error(program, &error))?;
        if !output.status.success() {
            let description = format!("{}: {}", output.status, remainder.trim());
            return Err(program_error(program, &description));
        }
        Ok(String::from_utf8_lossy(&output.stdout).into_owned())
    }

    fn try_exchange_pin(
        &self,
        child: &mut Child,
        program: &str,
        input: &str,
        prompt: &str,
    ) -> Result<String, Error> {
        let mut stdin: ChildStdin = child
            .stdin
            .take()
            .ok_or_else(|| program_error(program, &"standard input absent"))?;
        stdin
            .write_all(input.as_bytes())
            .map_err(|error| program_error(program, &error))?;
        let mut complaint = child
            .stderr
            .take()
            .ok_or_else(|| program_error(program, &"standard error absent"))?;
        let mut complaint_text = String::new();
        let mut buffer = [0; 256];
        while !complaint_text.contains(PIN_PROMPT) {
            let length = complaint
                .read(&mut buffer)
                .map_err(|error| program_error(program, &error))?;
            if length == 0 {
                break;
            }
            let chunk = buffer.get(..length).unwrap_or_default();
            complaint_text.push_str(&String::from_utf8_lossy(chunk));
        }
        if complaint_text.contains(PIN_PROMPT) {
            let pin = self
                .passphrase_source
                .try_read_passphrase(prompt)
                .map_err(|error| program_error("pinentry", &error))?;
            let pin_line = format!("{pin}\n");
            stdin
                .write_all(pin_line.as_bytes())
                .map_err(|error| program_error(program, &error))?;
        }
        drop(stdin);
        let mut remainder = String::new();
        complaint
            .read_to_string(&mut remainder)
            .map_err(|error| program_error(program, &error))?;
        Ok(remainder)
    }

    fn try_assert(&self, device: &CardDevice, input: &str) -> Result<AssertionOutcome, Error> {
        let mut child = Command::new("fido2-assert")
            .args(["-G", "-r", "-h", &device.path])
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::piped())
            .spawn()
            .map_err(|error| program_error("fido2-assert", &error))?;
        let pid = self.children.insert(&child);
        let delivery = match child.stdin.take() {
            Some(mut stdin) => stdin.write_all(input.as_bytes()),
            None => Ok(()),
        };
        let output = child.wait_with_output();
        self.children.remove(pid);
        delivery.map_err(|error| program_error("fido2-assert", &error))?;
        let output = output.map_err(|error| program_error("fido2-assert", &error))?;
        if output.status.success() {
            let answer = String::from_utf8_lossy(&output.stdout).into_owned();
            let secrets = secrets(&answer);
            return Ok(AssertionOutcome::Secrets { secrets });
        }
        let complaint = String::from_utf8_lossy(&output.stderr);
        if complaint.contains(CREDENTIAL_ABSENCE_ERROR) {
            return Ok(AssertionOutcome::CredentialAbsence);
        }
        eprint!("{complaint}");
        Ok(AssertionOutcome::Refusal)
    }

    fn try_make_device_credential(
        &self,
        device: &CardDevice,
        relying_party: &str,
    ) -> Result<(), Error> {
        let input =
            format!("{CLIENT_DATA_HASH}\n{relying_party}\n{USER_NAME}\n{USER_IDENTIFIER}\n");
        note(&format!(
            "{device}: makes the resident credential of the relying party {relying_party}. It asks \
             for the FIDO2 PIN of the card, not its PIV PIN, and for a touch."
        ));
        let arguments = ["-M", "-r", "-h", device.path.as_str()];
        if terminal_presence() {
            self.try_run("fido2-cred", &arguments, &input)?;
            return Ok(());
        }
        let prompt = format!("FIDO2 PIN of the {device} for the relying party {relying_party}");
        self.try_run_with_pin("fido2-cred", &arguments, &input, &prompt)?;
        Ok(())
    }

    fn try_list_devices(&self) -> Result<Vec<CardDevice>, Error> {
        let listing = self.try_run("fido2-token", &["-L"], "")?;
        let devices = card_devices(&listing);
        if devices.is_empty() {
            return Err(program_error("fido2-token", &"no card is plugged in"));
        }
        Ok(devices)
    }

    fn try_make_credential_here(&self, relying_party: &str) -> Result<(), Error> {
        let challenge = CardChallenge {
            relying_party: relying_party.to_owned(),
            salt: CLIENT_DATA_HASH.to_owned(),
        };
        let absence = CredentialAbsence::Creation;
        let gathering = CardGathering::Collection;
        let secrets = self.try_read_secrets_here(&challenge, absence, gathering)?;
        if secrets.is_empty() {
            let description = format!("no card keeps a credential of {relying_party}");
            return Err(program_error("fido2", &description));
        }
        Ok(())
    }

    fn try_assert_devices(
        &self,
        devices: &[&CardDevice],
        input: &str,
        gathering: CardGathering,
    ) -> Result<Vec<DeviceOutcome>, Error> {
        let (sender, receiver) = mpsc::channel();
        let mut outcomes = Vec::new();
        std::thread::scope(|scope| {
            let mut handles = Vec::new();
            for (position, device) in devices.iter().enumerate() {
                let device_sender = sender.clone();
                handles.push(scope.spawn(move || {
                    let assertion = self.try_assert(device, input);
                    let outcome = DeviceOutcome {
                        position,
                        assertion,
                    };
                    device_sender
                        .send(outcome)
                        .map_err(|error| program_error("fido2", &error))
                }));
            }
            drop(sender);
            let mut decision = RaceDecision::Open;
            for outcome in &receiver {
                outcomes.push(outcome);
                if gathering == CardGathering::Race
                    && decision == RaceDecision::Open
                    && answer_presence(&outcomes)
                {
                    decision = RaceDecision::Closed;
                    self.children.stop_children();
                }
            }
            for handle in handles {
                match handle.join() {
                    Ok(delivery) => delivery?,
                    Err(_) => return Err(program_error("fido2", &"an asking thread panicked")),
                }
            }
            Ok(())
        })?;
        outcomes.sort_by_key(|outcome| outcome.position);
        Ok(outcomes)
    }

    fn try_read_secrets_here(
        &self,
        challenge: &CardChallenge,
        absence: CredentialAbsence,
        gathering: CardGathering,
    ) -> Result<Vec<String>, Error> {
        let input = format!(
            "{CLIENT_DATA_HASH}\n{}\n{}\n",
            challenge.relying_party, challenge.salt
        );
        let relying_party = &challenge.relying_party;
        let devices = self.try_list_devices()?;
        let device_references: Vec<&CardDevice> = devices.iter().collect();
        for device in &device_references {
            note(&format!(
                "{device}: reads the hmac-secret of the relying party {relying_party}. No PIN, \
                 touch the card."
            ));
        }
        let mut outcomes = self.try_assert_devices(&device_references, &input, gathering)?;
        let mut errors = Vec::new();
        if absence == CredentialAbsence::Creation {
            let absent_devices: Vec<&CardDevice> = outcomes
                .iter()
                .filter(|outcome| {
                    matches!(outcome.assertion, Ok(AssertionOutcome::CredentialAbsence))
                })
                .filter_map(|outcome| device_references.get(outcome.position).copied())
                .collect();
            let mut credential_devices = Vec::new();
            for device in absent_devices {
                note(&format!(
                    "{device}: keeps no credential of the relying party {relying_party}."
                ));
                match self.try_make_device_credential(device, relying_party) {
                    Ok(()) => credential_devices.push(device),
                    Err(error) => errors.push(error),
                }
            }
            for device in &credential_devices {
                note(&format!(
                    "{device}: reads the hmac-secret of the relying party {relying_party}. No \
                     PIN, touch the card."
                ));
            }
            let renewed_outcomes =
                self.try_assert_devices(&credential_devices, &input, gathering)?;
            outcomes.extend(renewed_outcomes);
        }
        for outcome in &outcomes {
            if let Err(error) = &outcome.assertion {
                errors.push(error.clone());
            }
        }
        let claimed_secrets = device_secrets(&outcomes);
        if claimed_secrets.is_empty() && !errors.is_empty() {
            let descriptions: Vec<String> = errors.iter().map(ToString::to_string).collect();
            let description = descriptions.join("; ");
            return Err(program_error("fido2", &description));
        }
        for error in &errors {
            eprintln!("error: {error}");
        }
        Ok(claimed_secrets)
    }

    fn try_answer_here(&self, request: CardRequest<'_>) -> Result<Vec<String>, Error> {
        match request {
            CardRequest::Credential { relying_party } => self
                .try_make_credential_here(relying_party)
                .map(|()| vec![relying_party.to_owned()]),
            CardRequest::Secret {
                challenge,
                absence,
                gathering,
            } => self.try_read_secrets_here(challenge, absence, gathering),
        }
    }

    fn try_race(&self, request: CardRequest<'_>) -> Result<Vec<String>, Error> {
        let places = try_read_places()?;
        if places.len() == 1 {
            return self.try_answer_here(request);
        }
        let words = card_request_words(&request);
        for word in &words {
            try_check_shell_word(word)?;
        }
        let names: Vec<String> = places.iter().map(ToString::to_string).collect();
        let name_text = names.join(", ");
        note(&format!("cymenixos: FIDO2 race: {name_text}"));
        let mut remotes = Vec::new();
        for place in places.iter().skip(1) {
            let remote = remote_command(&place.to_string(), &words)
                .stdin(Stdio::piped())
                .stdout(Stdio::piped())
                .stderr(Stdio::inherit())
                .spawn();
            remotes.push(remote);
        }
        let outcomes = self.race_outcomes(request, &places, remotes)?;
        let absence_error = program_error("fido2", &format!("no card answered: {name_text}"));
        match request.gathering() {
            CardGathering::Race => {
                let Some(winner) = maybe_winner(&outcomes) else {
                    return Err(absence_error);
                };
                if let Some(place) = places.get(winner.position) {
                    note(&format!("cymenixos: FIDO2 answered: {place}"));
                }
                winner.secrets.clone()
            }
            CardGathering::Collection => {
                let collection = collected_secrets(&outcomes);
                if collection.is_empty() {
                    return Err(absence_error);
                }
                let mut answering_positions: Vec<usize> = outcomes
                    .iter()
                    .filter(|outcome| {
                        outcome
                            .secrets
                            .as_ref()
                            .is_ok_and(|secrets| !secrets.is_empty())
                    })
                    .map(|outcome| outcome.position)
                    .collect();
                answering_positions.sort_unstable();
                let answering_names: Vec<String> = answering_positions
                    .iter()
                    .filter_map(|position| places.get(*position))
                    .map(ToString::to_string)
                    .collect();
                let answering_text = answering_names.join(", ");
                note(&format!("cymenixos: FIDO2 answered: {answering_text}"));
                Ok(collection)
            }
        }
    }

    fn race_outcomes(
        &self,
        request: CardRequest<'_>,
        places: &[CardPlace],
        remotes: Vec<io::Result<Child>>,
    ) -> Result<Vec<PlaceOutcome>, Error> {
        let (sender, receiver) = mpsc::channel();
        let mut outcomes = Vec::new();
        std::thread::scope(|scope| {
            let mut handles = Vec::new();
            let mut inputs: Vec<Option<ChildStdin>> = vec![None];
            let local_sender = sender.clone();
            handles.push(scope.spawn(move || {
                let secrets = self.try_answer_here(request);
                let outcome = PlaceOutcome {
                    position: 0,
                    secrets,
                };
                local_sender
                    .send(outcome)
                    .map_err(|error| program_error("fido2", &error))
            }));
            for (offset, (remote, place)) in
                remotes.into_iter().zip(places.iter().skip(1)).enumerate()
            {
                let position = offset + 1;
                let remote_sender = sender.clone();
                let mut child = match remote {
                    Ok(child) => child,
                    Err(error) => {
                        inputs.push(None);
                        let outcome = PlaceOutcome {
                            position,
                            secrets: Err(program_error("ssh", &error)),
                        };
                        remote_sender
                            .send(outcome)
                            .map_err(|send_error| program_error("fido2", &send_error))?;
                        continue;
                    }
                };
                inputs.push(child.stdin.take());
                handles.push(scope.spawn(move || {
                    let output = child.wait_with_output();
                    let secrets = place_report(place, request, output);
                    let outcome = PlaceOutcome { position, secrets };
                    remote_sender
                        .send(outcome)
                        .map_err(|error| program_error("fido2", &error))
                }));
            }
            drop(sender);
            let mut decision = RaceDecision::Open;
            for outcome in &receiver {
                outcomes.push(outcome);
                if request.gathering() == CardGathering::Race
                    && decision == RaceDecision::Open
                    && maybe_winner(&outcomes).is_some()
                {
                    decision = RaceDecision::Closed;
                    let finished: Vec<usize> = outcomes.iter().map(|done| done.position).collect();
                    if !finished.contains(&0) {
                        self.children.stop_children();
                        self.passphrase_source.stop_requests();
                    }
                    for (position, input) in inputs.iter_mut().enumerate() {
                        if !finished.contains(&position) {
                            input.take();
                        }
                    }
                }
            }
            for handle in handles {
                match handle.join() {
                    Ok(delivery) => delivery?,
                    Err(_) => return Err(program_error("fido2", &"a racing thread panicked")),
                }
            }
            Ok(())
        })?;
        Ok(outcomes)
    }
}

impl<P: PassphraseSource + Sync> card_reader::CardReader for CardReader<P> {
    type Error = Error;

    fn try_make_credential(&self, relying_party: &str) -> Result<(), Self::Error> {
        match self.reach {
            CardReach::Here => {
                watch_input();
                self.try_make_credential_here(relying_party)
            }
            CardReach::Everywhere => {
                let request = CardRequest::Credential { relying_party };
                self.try_race(request).map(|_| ())
            }
        }
    }

    fn try_read_secrets(
        &self,
        challenge: &CardChallenge,
        absence: CredentialAbsence,
        gathering: CardGathering,
    ) -> Result<Vec<String>, Self::Error> {
        match self.reach {
            CardReach::Here => {
                watch_input();
                self.try_read_secrets_here(challenge, absence, gathering)
            }
            CardReach::Everywhere => {
                let request = CardRequest::Secret {
                    challenge,
                    absence,
                    gathering,
                };
                self.try_race(request)
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn outcome_factory(position: usize, secrets: Result<&[&str], &str>) -> PlaceOutcome {
        PlaceOutcome {
            position,
            secrets: secrets
                .map(|found| found.iter().copied().map(str::to_owned).collect())
                .map_err(|description| program_error("ssh nani", &description)),
        }
    }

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

    #[test]
    fn the_report_of_another_machine_names_every_secret_on_a_line() {
        let report = "cymenixos: secret first\ncymenixos: secret second\n";

        let claimed_secrets = reported_secrets(report);

        assert_eq!(
            claimed_secrets,
            vec!["first".to_owned(), "second".to_owned()]
        );
    }

    #[test]
    fn a_request_for_secrets_reaches_another_machine_as_the_request_card_secret() {
        let challenge = CardChallenge {
            relying_party: "oro".to_owned(),
            salt: "AAEC+/8=".to_owned(),
        };
        let request = CardRequest::Secret {
            challenge: &challenge,
            absence: CredentialAbsence::Creation,
            gathering: CardGathering::Race,
        };

        let words = card_request_words(&request);

        assert_eq!(
            words,
            [
                "cymenixos",
                "card",
                "secret",
                "--relying-party",
                "oro",
                "--salt",
                "AAEC+/8=",
                "--creation"
            ]
        );
    }

    #[test]
    fn a_request_for_the_secrets_of_every_card_reaches_another_machine_with_collection() {
        let challenge = CardChallenge {
            relying_party: "oro".to_owned(),
            salt: "AAEC".to_owned(),
        };
        let request = CardRequest::Secret {
            challenge: &challenge,
            absence: CredentialAbsence::Omission,
            gathering: CardGathering::Collection,
        };

        let words = card_request_words(&request);

        assert_eq!(
            words,
            [
                "cymenixos",
                "card",
                "secret",
                "--relying-party",
                "oro",
                "--salt",
                "AAEC",
                "--collection"
            ]
        );
    }

    #[test]
    fn a_request_for_a_credential_waits_for_every_card() {
        let request = CardRequest::Credential {
            relying_party: "oro",
        };

        let gathering = request.gathering();

        assert_eq!(gathering, CardGathering::Collection);
    }

    #[test]
    fn a_collection_takes_the_secrets_of_every_place_that_answers_in_the_order_of_the_places() {
        let outcomes = [
            outcome_factory(2, Ok(&["third", "first"])),
            outcome_factory(1, Err("connection refused")),
            outcome_factory(0, Ok(&["first", "second"])),
            outcome_factory(3, Ok(&[])),
        ];

        let collection = collected_secrets(&outcomes);

        assert_eq!(
            collection,
            vec!["first".to_owned(), "second".to_owned(), "third".to_owned()]
        );
    }

    #[test]
    fn the_secrets_of_the_devices_here_are_those_of_every_device_that_answers() {
        let outcomes = [
            DeviceOutcome {
                position: 0,
                assertion: Ok(AssertionOutcome::Refusal),
            },
            DeviceOutcome {
                position: 1,
                assertion: Ok(AssertionOutcome::Secrets {
                    secrets: vec!["first".to_owned()],
                }),
            },
            DeviceOutcome {
                position: 2,
                assertion: Ok(AssertionOutcome::CredentialAbsence),
            },
            DeviceOutcome {
                position: 3,
                assertion: Ok(AssertionOutcome::Secrets {
                    secrets: vec!["second".to_owned()],
                }),
            },
        ];

        let claimed_secrets = device_secrets(&outcomes);

        assert_eq!(
            claimed_secrets,
            vec!["first".to_owned(), "second".to_owned()]
        );
        assert!(answer_presence(&outcomes));
    }

    #[test]
    fn devices_without_a_credential_or_an_answer_end_no_race() {
        let outcomes = [
            DeviceOutcome {
                position: 0,
                assertion: Ok(AssertionOutcome::CredentialAbsence),
            },
            DeviceOutcome {
                position: 1,
                assertion: Err(program_error("fido2-assert", &"busy")),
            },
        ];

        let presence = answer_presence(&outcomes);

        assert!(!presence);
    }

    #[test]
    fn a_request_for_a_credential_reaches_another_machine_as_the_request_card_credential() {
        let request = CardRequest::Credential {
            relying_party: "oro",
        };

        let words = card_request_words(&request);

        assert_eq!(
            words,
            ["cymenixos", "card", "credential", "--relying-party", "oro"]
        );
    }

    #[test]
    fn a_remote_request_names_the_machine_after_the_options_and_the_request_as_its_command() {
        let words = ["cymenixos".to_owned(), "card".to_owned()];

        let command = remote_command("nani", &words);

        let arguments: Vec<String> = command
            .get_args()
            .map(|argument| argument.to_string_lossy().into_owned())
            .collect();
        assert_eq!(
            arguments.get(8..),
            Some(
                [
                    "--".to_owned(),
                    "nani".to_owned(),
                    "cymenixos".to_owned(),
                    "card".to_owned()
                ]
                .as_slice()
            )
        );
    }

    #[test]
    fn a_word_the_shell_would_split_reaches_no_machine() {
        let word = "oro; reboot";

        let check = try_check_shell_word(word);

        assert_eq!(
            check,
            Err(program_error(
                "ssh",
                &"oro; reboot contains ';', which reaches no machine unquoted"
            ))
        );
    }

    #[test]
    fn a_salt_in_base64_reaches_another_machine_unquoted() {
        let word = "AAECAwQFBgcICQoLDA0ODxAREhMUFRYXGBkaGxwdHh8+/w==";

        let check = try_check_shell_word(word);

        assert_eq!(check, Ok(()));
    }

    #[test]
    fn the_first_place_whose_cards_answer_wins_the_race() {
        let outcomes = [
            outcome_factory(1, Err("connection refused")),
            outcome_factory(2, Ok(&[])),
            outcome_factory(0, Ok(&["secret"])),
            outcome_factory(3, Ok(&["other"])),
        ];

        let winner = maybe_winner(&outcomes);

        assert_eq!(winner.map(|outcome| outcome.position), Some(0));
    }

    #[test]
    fn a_race_where_no_card_answers_has_no_winner() {
        let outcomes = [
            outcome_factory(0, Err("no card is plugged in")),
            outcome_factory(1, Ok(&[])),
        ];

        let winner = maybe_winner(&outcomes);

        assert_eq!(winner, None);
    }
}
