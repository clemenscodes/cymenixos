pub mod assertion_outcome;
pub mod card_location;
pub mod card_reach;
pub mod child_registry;
pub mod device_announcement;
pub mod device_notice;
pub mod device_outcome;
pub mod location_outcome;
pub mod parts;
pub mod race_decision;

use core::fmt;
use std::env;
use std::fs;
use std::io;
use std::io::IsTerminal as _;
use std::io::Read as _;
use std::io::Write as _;
use std::os::unix::fs::FileTypeExt as _;
use std::os::unix::net::UnixStream;
use std::path::Path;
use std::process::Child;
use std::process::ChildStdin;
use std::process::Command;
use std::process::Output;
use std::process::Stdio;
use std::sync::Arc;
use std::sync::Mutex;
use std::sync::mpsc;

use base64::Engine as _;
use base64::prelude::BASE64_STANDARD;
use fido_device::Device;
use fido_device::HmacRequest;
use rustix::process::Signal;
use rustix::process::kill_current_process_group;
use transition_application::port::card_notice::CardNotice;
use transition_application::port::card_reader;
use transition_application::port::card_reader::CardChallenge;
use transition_application::port::card_reader::CardGathering;
use transition_application::port::card_reader::CardRoute;
use transition_application::port::card_reader::CredentialAbsence;
use transition_application::port::card_reader::secret_pair::SecretPair;
use transition_application::port::source::passphrase::PassphraseSource;

use assertion_outcome::AssertionOutcome;
use card_location::CardLocation;
use card_reach::CardReach;
use child_registry::ChildRegistry;
use device_announcement::DeviceAnnouncement;
use device_notice::DeviceNotice;
use device_outcome::DeviceOutcome;
use location_outcome::LocationOutcome;
use parts::CardReaderParts;
use race_decision::RaceDecision;

const CLIENT_DATA_HASH: &str = "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
const USER_NAME: &str = "owner";
const USER_IDENTIFIER: &str = "b3duZXI=";
const PIN_PROMPT: &str = "Enter PIN";
const TERMINAL_PATH: &str = "/dev/tty";
const RUNTIME_VARIABLE: &str = "XDG_RUNTIME_DIR";
const SECRET_PREFIX: &str = "cymenixos: secret ";
const FORWARDED_SOCKETS: [&str; 2] = ["gnupg-remote/S.gpg-agent", "p11-kit-remote/pkcs11"];
const PIN_REFUSAL_ERROR: &str = "FIDO_ERR_PIN_INVALID";
const SHELL_WORD_CHARACTERS: &str = "+/=._:-@";
const HALF_BYTES: usize = 32;
const CARD_POLL: std::time::Duration = std::time::Duration::from_secs(1);
const SMART_CARD_PREFIX: &str = "pcsc://";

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

pub struct CardReader<P, N> {
    reach: CardReach,
    passphrase_source: P,
    card_notice: N,
    children: Arc<ChildRegistry>,
    answers: Mutex<Vec<String>>,
}

impl<P, N> From<CardReaderParts<P, N>> for CardReader<P, N> {
    fn from(parts: CardReaderParts<P, N>) -> Self {
        let CardReaderParts {
            reach,
            passphrase_source,
            card_notice,
        } = parts;
        Self {
            reach,
            passphrase_source,
            card_notice,
            children: Arc::new(ChildRegistry::default()),
            answers: Mutex::new(Vec::new()),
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
    let devices: Vec<CardDevice> = listing
        .lines()
        .filter_map(|line| line.split_once(": "))
        .map(|(path, rest)| CardDevice {
            path: path.to_owned(),
            description: rest
                .rsplit_once('(')
                .map_or(rest, |(_, name)| name.trim_end_matches(')'))
                .to_owned(),
        })
        .collect();
    let direct_presence = devices
        .iter()
        .any(|device| !device.path.starts_with(SMART_CARD_PREFIX));
    if !direct_presence {
        return devices;
    }
    devices
        .into_iter()
        .filter(|device| !device.path.starts_with(SMART_CARD_PREFIX))
        .collect()
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum PinRefusal {
    Absence,
    Presence,
}

fn credential_pin_prompt(device: &CardDevice, relying_party: &str, refusal: PinRefusal) -> String {
    let request = format!(
        "Enter the FIDO2 PIN to create the resident credential of {relying_party}.\n\nApplet: \
         FIDO2\nRelying party: {relying_party}\nCard: {} at {}\n\nThen touch the card.",
        device.description, device.path
    );
    match refusal {
        PinRefusal::Absence => request,
        PinRefusal::Presence => {
            format!("Wrong FIDO2 PIN. Each wrong PIN costs the card a try.\n\n{request}")
        }
    }
}

fn note(text: &str) {
    eprintln!("{text}");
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
                CardGathering::Collection { .. } => words.push("--collection".to_owned()),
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
            Self::Credential { .. } => CardGathering::Collection { card_count: 0 },
            Self::Secret { gathering, .. } => *gathering,
        }
    }

    #[must_use]
    pub fn purpose(&self) -> String {
        match self {
            Self::Credential { relying_party } => {
                format!("to create the resident credential of {relying_party}")
            }
            Self::Secret { challenge, .. } => {
                format!("for the disks of {}", challenge.relying_party)
            }
        }
    }

    #[must_use]
    pub fn applet_lines(&self) -> String {
        match self {
            Self::Credential { relying_party } => {
                format!("Applet: FIDO2, resident credential\nRelying party: {relying_party}")
            }
            Self::Secret { challenge, .. } => format!(
                "Applet: FIDO2, hmac-secret\nRelying party: {}\nPIN: none",
                challenge.relying_party
            ),
        }
    }

    #[must_use]
    pub const fn closing_line(&self) -> &'static str {
        match self {
            Self::Credential { .. } => {
                "Cards without this credential will then ask for their FIDO2 PIN."
            }
            Self::Secret { .. } => "A card that answered stops blinking.",
        }
    }
}

#[must_use]
pub fn notice_text(request: &CardRequest<'_>, answered: usize) -> String {
    let purpose = request.purpose();
    let applet_lines = request.applet_lines();
    let closing_line = request.closing_line();
    match request.gathering() {
        CardGathering::Race => format!(
            "Touch a blinking card {purpose}.\n\n{applet_lines}\n\nAll other cards stop blinking \
             immediately."
        ),
        CardGathering::Collection { card_count } if card_count > 0 => format!(
            "Touch each of your cards, one after another, {purpose}.\n\n{applet_lines}\nAnswered: \
             {answered} of {card_count}\n\n{closing_line}\nA card that is still blinking from the \
             PIV step may need a second touch."
        ),
        CardGathering::Collection { .. } => format!(
            "Touch every plugged card, one after another, {purpose}.\n\n{applet_lines}\nAnswered: \
             {answered}\n\n{closing_line}"
        ),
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
            if metadata.file_type().is_socket()
                && UnixStream::connect(&socket).is_ok()
                && !machines.contains(&name)
            {
                machines.push(name);
            }
        }
    }
    machines.sort();
    Ok(machines)
}

#[must_use]
pub fn card_locations(machines: Vec<String>, routes: &[CardRoute]) -> Vec<CardLocation> {
    let mut locations = vec![CardLocation::Here];
    let route_presence = |name: &String| routes.iter().any(|route| &route.name == name);
    locations.extend(
        machines
            .into_iter()
            .filter(|name| !route_presence(name))
            .map(|name| CardLocation::Machine { name }),
    );
    locations.extend(
        routes
            .iter()
            .cloned()
            .map(|route| CardLocation::Route { route }),
    );
    locations
}

fn try_read_locations(routes: &[CardRoute]) -> Result<Vec<CardLocation>, Error> {
    let runtime_directory = match env::var(RUNTIME_VARIABLE) {
        Ok(directory) => directory,
        Err(env::VarError::NotPresent) => return Ok(card_locations(Vec::new(), routes)),
        Err(error) => return Err(program_error(RUNTIME_VARIABLE, &error)),
    };
    let machines = try_read_machines(Path::new(&runtime_directory))?;
    Ok(card_locations(machines, routes))
}

#[must_use]
pub fn maybe_winner(outcomes: &[LocationOutcome]) -> Option<&LocationOutcome> {
    outcomes.iter().find(|outcome| {
        outcome
            .secrets
            .as_ref()
            .is_ok_and(|secrets| !secrets.is_empty())
    })
}

#[must_use]
pub fn race_decision(gathering: CardGathering, outcomes: &[LocationOutcome]) -> bool {
    match gathering {
        CardGathering::Race => maybe_winner(outcomes).is_some(),
        CardGathering::Collection { card_count } => {
            card_count > 0 && collected_secrets(outcomes).len() >= card_count
        }
    }
}

#[must_use]
pub fn collected_secrets(outcomes: &[LocationOutcome]) -> Vec<String> {
    let mut ordered_outcomes: Vec<&LocationOutcome> = outcomes.iter().collect();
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
pub fn repeated_positions(
    gathering: CardGathering,
    reach: CardReach,
    outcomes: &[DeviceOutcome],
) -> Vec<usize> {
    let answered = device_secrets(outcomes).len();
    let decided = match (gathering, reach) {
        (CardGathering::Race, _) => answered > 0,
        (CardGathering::Collection { card_count }, _) if card_count > 0 => answered >= card_count,
        (CardGathering::Collection { .. }, CardReach::Here) => false,
        (CardGathering::Collection { .. }, CardReach::Everywhere) => true,
    };
    if decided {
        return Vec::new();
    }
    outcomes
        .iter()
        .filter(|outcome| matches!(outcome.assertion, Err(_) | Ok(AssertionOutcome::Refusal)))
        .map(|outcome| outcome.position)
        .collect()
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

fn positioned_devices<'device>(
    devices: &[&'device CardDevice],
    positions: &[usize],
) -> Vec<&'device CardDevice> {
    positions
        .iter()
        .filter_map(|position| devices.get(*position).copied())
        .collect()
}

#[must_use]
pub fn merged_outcomes(
    outcomes: Vec<DeviceOutcome>,
    positions: &[usize],
    renewed: Vec<DeviceOutcome>,
) -> Vec<DeviceOutcome> {
    let mut merged: Vec<DeviceOutcome> = outcomes
        .into_iter()
        .filter(|outcome| !positions.contains(&outcome.position))
        .collect();
    merged.extend(renewed.into_iter().filter_map(|outcome| {
        let position = positions.get(outcome.position).copied()?;
        Some(DeviceOutcome {
            position,
            assertion: outcome.assertion,
        })
    }));
    merged.sort_by_key(|outcome| outcome.position);
    merged
}

fn try_decode(text: &str) -> Result<Vec<u8>, Error> {
    BASE64_STANDARD
        .decode(text)
        .map_err(|error| program_error("fido2", &format!("{text}: {error}")))
}

pub fn try_hmac_request(challenge: &CardChallenge) -> Result<HmacRequest, Error> {
    let hash_bytes = try_decode(CLIENT_DATA_HASH)?;
    let client_data_hash: [u8; HALF_BYTES] = hash_bytes
        .try_into()
        .map_err(|_| program_error("fido2", &"the hash of the client data is no 32 bytes"))?;
    let salt = try_decode(&challenge.salt)?;
    HmacRequest::try_new(client_data_hash, &challenge.relying_party, &salt)
        .map_err(|error| program_error("fido2", &error))
}

fn watch_input(children: &Arc<ChildRegistry>) {
    if io::stdin().is_terminal() {
        return;
    }
    let children = Arc::clone(children);
    std::thread::spawn(move || {
        let mut input = Vec::new();
        let reading = io::stdin().read_to_end(&mut input);
        if let Err(error) = reading {
            eprintln!("cymenixos: standard input: {error}");
        }
        children.cancel_devices();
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

#[must_use]
pub fn remote_command(location: &CardLocation, words: &[String]) -> Command {
    match location {
        CardLocation::Route { route } => {
            let mut command = Command::new(&route.program);
            command.args(&route.arguments).args(words);
            command
        }
        CardLocation::Here | CardLocation::Machine { .. } => {
            let mut command = Command::new("ssh");
            command
                .args(["-o", "BatchMode=yes", "-o", "ConnectTimeout=5"])
                .args(["-o", "ServerAliveInterval=5", "-o", "ServerAliveCountMax=6"])
                .args(["-o", "ClearAllForwardings=yes"])
                .arg("--")
                .arg(location.to_string())
                .args(words);
            command
        }
    }
}

fn location_report(
    location: &CardLocation,
    request: CardRequest<'_>,
    output: io::Result<Output>,
) -> Result<Vec<String>, Error> {
    let program = format!("ssh {location}");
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

impl<P: PassphraseSource + Sync, N: CardNotice + Sync> CardReader<P, N> {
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
                .try_read_pin(prompt)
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

    fn assertion_outcome(&self, device: &CardDevice, request: &HmacRequest) -> AssertionOutcome {
        let card = match Device::try_open(&device.path) {
            Ok(card) => Arc::new(card),
            Err(error) => {
                eprintln!("{device}: {error}");
                return AssertionOutcome::Refusal;
            }
        };
        self.children.insert_device(&card);
        let answer = card.try_read_hmac_secrets(request);
        self.children.remove_device(&card);
        match answer {
            Ok(secrets) => AssertionOutcome::Secrets {
                secrets: secrets
                    .iter()
                    .map(|secret| BASE64_STANDARD.encode(secret))
                    .collect(),
            },
            Err(error) if error.credential_absence() => AssertionOutcome::CredentialAbsence,
            Err(error) if error.cancellation() => AssertionOutcome::Refusal,
            Err(error) => {
                eprintln!("{device}: {error}");
                AssertionOutcome::Refusal
            }
        }
    }

    fn try_make_device_credential(
        &self,
        device: &CardDevice,
        relying_party: &str,
    ) -> Result<(), Error> {
        let input =
            format!("{CLIENT_DATA_HASH}\n{relying_party}\n{USER_NAME}\n{USER_IDENTIFIER}\n");
        note(&format!(
            "{device}: makes the resident credential of the relying party {relying_party}. It \
             asks for the FIDO2 PIN of the card, not its PIV PIN, and for a touch."
        ));
        let arguments = ["-M", "-r", "-h", device.path.as_str()];
        if terminal_presence() {
            self.try_run("fido2-cred", &arguments, &input)?;
            return Ok(());
        }
        self.card_notice.close();
        let mut refusal = PinRefusal::Absence;
        loop {
            let prompt = credential_pin_prompt(device, relying_party, refusal);
            match self.try_run_with_pin("fido2-cred", &arguments, &input, &prompt) {
                Ok(_) => return Ok(()),
                Err(error) if error.description.contains(PIN_REFUSAL_ERROR) => {
                    note(&format!("{device}: refused the FIDO2 PIN. It asks again."));
                    refusal = PinRefusal::Presence;
                }
                Err(error) => return Err(error),
            }
        }
    }

    fn try_list_devices(&self) -> Result<Vec<CardDevice>, Error> {
        let mut announcement = RaceDecision::Open;
        loop {
            let listing = self.try_run("fido2-token", &["-L"], "")?;
            let devices = card_devices(&listing);
            if !devices.is_empty() {
                return Ok(devices);
            }
            match self.children.decision() {
                RaceDecision::Open => {}
                RaceDecision::Closed => {
                    return Err(program_error("fido2", &"another card answered"));
                }
            }
            if announcement == RaceDecision::Open {
                announcement = RaceDecision::Closed;
                note("cymenixos: FIDO2 here: waiting for a card");
            }
            std::thread::sleep(CARD_POLL);
        }
    }

    fn try_make_credential_here(
        &self,
        relying_party: &str,
        announcement: &DeviceAnnouncement<'_>,
    ) -> Result<(), Error> {
        let challenge = CardChallenge {
            relying_party: relying_party.to_owned(),
            salt: CLIENT_DATA_HASH.to_owned(),
        };
        let absence = CredentialAbsence::Creation;
        let gathering = CardGathering::Collection { card_count: 0 };
        let secrets = self.try_read_secrets_here(&challenge, absence, gathering, announcement)?;
        if secrets.is_empty() {
            let description = format!("no card retains a credential of {relying_party}");
            return Err(program_error("fido2", &description));
        }
        Ok(())
    }

    fn try_assert_devices(
        &self,
        devices: &[&CardDevice],
        request: &HmacRequest,
        gathering: CardGathering,
        progress: &(dyn Fn(&[DeviceOutcome]) + Sync),
    ) -> Result<Vec<DeviceOutcome>, Error> {
        let (sender, receiver) = mpsc::channel();
        let mut outcomes = Vec::new();
        std::thread::scope(|scope| {
            let mut handles = Vec::new();
            for (position, device) in devices.iter().enumerate() {
                let device_sender = sender.clone();
                handles.push(scope.spawn(move || {
                    let assertion = Ok(self.assertion_outcome(device, request));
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
                progress(&outcomes);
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

    fn announce_answers(&self, request: &CardRequest<'_>, secrets: &[String]) {
        let mut answers = match self.answers.lock() {
            Ok(answers) => answers,
            Err(poisoned) => poisoned.into_inner(),
        };
        let earlier = answers.len();
        for secret in secrets {
            if !answers.contains(secret) {
                answers.push(secret.clone());
            }
        }
        if answers.len() > earlier {
            self.card_notice.show(&notice_text(request, answers.len()));
        }
    }

    fn try_assert_round(
        &self,
        devices: &[&CardDevice],
        request: &HmacRequest,
        gathering: CardGathering,
        announcement: &DeviceAnnouncement<'_>,
    ) -> Result<Vec<DeviceOutcome>, Error> {
        let progress = |round: &[DeviceOutcome]| {
            let latest_answer = round
                .last()
                .is_some_and(|latest| answer_presence(core::slice::from_ref(latest)));
            if announcement.notice == DeviceNotice::Silent
                || gathering == CardGathering::Race
                || !latest_answer
            {
                return;
            }
            self.announce_answers(&announcement.request, &device_secrets(round));
        };
        self.try_assert_devices(devices, request, gathering, &progress)
    }

    fn try_read_secrets_here(
        &self,
        challenge: &CardChallenge,
        absence: CredentialAbsence,
        gathering: CardGathering,
        announcement: &DeviceAnnouncement<'_>,
    ) -> Result<Vec<String>, Error> {
        let request = try_hmac_request(challenge)?;
        let relying_party = &challenge.relying_party;
        let devices = self.try_list_devices()?;
        let device_references: Vec<&CardDevice> = devices.iter().collect();
        for device in &device_references {
            note(&format!(
                "{device}: reads the hmac-secret of the relying party {relying_party}. No PIN, \
                 touch the card."
            ));
        }
        let mut outcomes =
            self.try_assert_round(&device_references, &request, gathering, announcement)?;
        let mut errors = Vec::new();
        if absence == CredentialAbsence::Creation {
            let absent_positions: Vec<usize> = outcomes
                .iter()
                .filter(|outcome| {
                    matches!(outcome.assertion, Ok(AssertionOutcome::CredentialAbsence))
                })
                .map(|outcome| outcome.position)
                .collect();
            let mut credential_positions = Vec::new();
            for position in absent_positions {
                let Some(device) = device_references.get(position).copied() else {
                    continue;
                };
                note(&format!(
                    "{device}: retains no credential of the relying party {relying_party}."
                ));
                match self.try_make_device_credential(device, relying_party) {
                    Ok(()) => credential_positions.push(position),
                    Err(error) => errors.push(error),
                }
            }
            let credential_devices = positioned_devices(&device_references, &credential_positions);
            for device in &credential_devices {
                note(&format!(
                    "{device}: reads the hmac-secret of the relying party {relying_party}. No \
                     PIN, touch the card."
                ));
            }
            let renewed =
                self.try_assert_round(&credential_devices, &request, gathering, announcement)?;
            outcomes = merged_outcomes(outcomes, &credential_positions, renewed);
        }
        loop {
            let missing = repeated_positions(gathering, self.reach, &outcomes);
            if missing.is_empty() || self.children.decision() == RaceDecision::Closed {
                break;
            }
            std::thread::sleep(CARD_POLL);
            let missing_devices = positioned_devices(&device_references, &missing);
            for device in &missing_devices {
                note(&format!(
                    "{device}: missed its touch; touch the card for the relying party \
                     {relying_party}."
                ));
            }
            let repeated =
                self.try_assert_round(&missing_devices, &request, gathering, announcement)?;
            outcomes = merged_outcomes(outcomes, &missing, repeated);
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

    fn try_answer_here(
        &self,
        request: CardRequest<'_>,
        notice: DeviceNotice,
    ) -> Result<Vec<String>, Error> {
        let announcement = DeviceAnnouncement { notice, request };
        match request {
            CardRequest::Credential { relying_party } => self
                .try_make_credential_here(relying_party, &announcement)
                .map(|()| vec![relying_party.to_owned()]),
            CardRequest::Secret {
                challenge,
                absence,
                gathering,
            } => self.try_read_secrets_here(challenge, absence, gathering, &announcement),
        }
    }

    fn try_race(
        &self,
        request: CardRequest<'_>,
        routes: &[CardRoute],
    ) -> Result<Vec<String>, Error> {
        self.children.open_race();
        match self.answers.lock() {
            Ok(mut answers) => answers.clear(),
            Err(poisoned) => poisoned.into_inner().clear(),
        }
        let text = notice_text(&request, 0);
        self.card_notice.show(&text);
        let outcome = self.try_race_locations(request, routes);
        self.card_notice.close();
        outcome
    }

    fn try_race_locations(
        &self,
        request: CardRequest<'_>,
        routes: &[CardRoute],
    ) -> Result<Vec<String>, Error> {
        let locations = try_read_locations(routes)?;
        if locations.len() == 1 {
            return self.try_answer_here(request, DeviceNotice::Shown);
        }
        let words = card_request_words(&request);
        for word in &words {
            try_check_shell_word(word)?;
        }
        let names: Vec<String> = locations.iter().map(ToString::to_string).collect();
        let name_text = names.join(", ");
        note(&format!("cymenixos: FIDO2 race: {name_text}"));
        let mut remotes = Vec::new();
        for location in locations.iter().skip(1) {
            let remote = remote_command(location, &words)
                .stdin(Stdio::piped())
                .stdout(Stdio::piped())
                .stderr(Stdio::inherit())
                .spawn();
            remotes.push(remote);
        }
        let outcomes = self.race_outcomes(request, &locations, remotes)?;
        let absence_error = program_error("fido2", &format!("no card answered: {name_text}"));
        match request.gathering() {
            CardGathering::Race => {
                let Some(winner) = maybe_winner(&outcomes) else {
                    return Err(absence_error);
                };
                if let Some(location) = locations.get(winner.position) {
                    note(&format!("cymenixos: FIDO2 answered: {location}"));
                }
                winner.secrets.clone()
            }
            CardGathering::Collection { .. } => {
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
                    .filter_map(|position| locations.get(*position))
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
        locations: &[CardLocation],
        remotes: Vec<io::Result<Child>>,
    ) -> Result<Vec<LocationOutcome>, Error> {
        let (sender, receiver) = mpsc::channel();
        let mut outcomes = Vec::new();
        std::thread::scope(|scope| {
            let mut handles = Vec::new();
            let mut inputs: Vec<Option<ChildStdin>> = vec![None];
            let local_sender = sender.clone();
            handles.push(scope.spawn(move || {
                let secrets = self.try_answer_here(request, DeviceNotice::Shown);
                let outcome = LocationOutcome {
                    position: 0,
                    secrets,
                };
                local_sender
                    .send(outcome)
                    .map_err(|error| program_error("fido2", &error))
            }));
            for (offset, (remote, location)) in remotes
                .into_iter()
                .zip(locations.iter().skip(1))
                .enumerate()
            {
                let position = offset + 1;
                let remote_sender = sender.clone();
                let mut child = match remote {
                    Ok(child) => child,
                    Err(error) => {
                        inputs.push(None);
                        let outcome = LocationOutcome {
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
                    let secrets = location_report(location, request, output);
                    let outcome = LocationOutcome { position, secrets };
                    remote_sender
                        .send(outcome)
                        .map_err(|error| program_error("fido2", &error))
                }));
            }
            drop(sender);
            let mut decision = RaceDecision::Open;
            for outcome in &receiver {
                outcomes.push(outcome);
                if decision == RaceDecision::Open
                    && request.gathering() != CardGathering::Race
                    && outcomes
                        .last()
                        .is_some_and(|latest| maybe_winner(core::slice::from_ref(latest)).is_some())
                {
                    let secrets = collected_secrets(&outcomes);
                    self.announce_answers(&request, &secrets);
                }
                if decision == RaceDecision::Open && race_decision(request.gathering(), &outcomes) {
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

impl<P: PassphraseSource + Sync, N: CardNotice + Sync> card_reader::CardReader
    for CardReader<P, N>
{
    type Error = Error;

    fn try_make_credential(&self, relying_party: &str) -> Result<(), Self::Error> {
        match self.reach {
            CardReach::Here => {
                watch_input(&self.children);
                self.children.open_race();
                let request = CardRequest::Credential { relying_party };
                self.try_answer_here(request, DeviceNotice::Silent)
                    .map(|_| ())
            }
            CardReach::Everywhere => {
                let request = CardRequest::Credential { relying_party };
                self.try_race(request, &[]).map(|_| ())
            }
        }
    }

    fn try_read_secrets(
        &self,
        challenge: &CardChallenge,
        absence: CredentialAbsence,
        gathering: CardGathering,
        routes: &[CardRoute],
    ) -> Result<Vec<String>, Self::Error> {
        match self.reach {
            CardReach::Here => {
                watch_input(&self.children);
                self.children.open_race();
                let request = CardRequest::Secret {
                    challenge,
                    absence,
                    gathering,
                };
                self.try_answer_here(request, DeviceNotice::Silent)
            }
            CardReach::Everywhere => {
                let request = CardRequest::Secret {
                    challenge,
                    absence,
                    gathering,
                };
                self.try_race(request, routes)
            }
        }
    }

    fn try_read_secret_pairs(
        &self,
        challenge: &CardChallenge,
        sealing_salt: &str,
        absence: CredentialAbsence,
        gathering: CardGathering,
        routes: &[CardRoute],
    ) -> Result<Vec<SecretPair>, Self::Error> {
        let salts = try_join_salts(&challenge.salt, sealing_salt)?;
        let joined_challenge = CardChallenge {
            relying_party: challenge.relying_party.clone(),
            salt: salts,
        };
        let secrets = self.try_read_secrets(&joined_challenge, absence, gathering, routes)?;
        secrets
            .iter()
            .map(|secret| try_split_secret(secret))
            .collect()
    }
}

fn try_decode_half(text: &str) -> Result<[u8; HALF_BYTES], Error> {
    let bytes = BASE64_STANDARD
        .decode(text)
        .map_err(|error| program_error("fido2", &format!("{text}: {error}")))?;
    let length = bytes.len();
    bytes.try_into().map_err(|_| {
        let description = format!("{text} contains {length} bytes, not {HALF_BYTES}");
        program_error("fido2", &description)
    })
}

pub fn try_join_salts(salt: &str, sealing_salt: &str) -> Result<String, Error> {
    let first_half = try_decode_half(salt)?;
    let second_half = try_decode_half(sealing_salt)?;
    let joined_salts = [first_half, second_half].concat();
    Ok(BASE64_STANDARD.encode(joined_salts))
}

pub fn try_split_secret(secret: &str) -> Result<SecretPair, Error> {
    let bytes = BASE64_STANDARD
        .decode(secret)
        .map_err(|error| program_error("fido2", &error))?;
    let Some((first_half, second_half)) = bytes.split_at_checked(HALF_BYTES) else {
        let length = bytes.len();
        let description = format!("a secret of {length} bytes answers two salts");
        return Err(program_error("fido2", &description));
    };
    if second_half.len() != HALF_BYTES {
        let length = bytes.len();
        let description = format!("a secret of {length} bytes answers two salts");
        return Err(program_error("fido2", &description));
    }
    Ok(SecretPair {
        secret: BASE64_STANDARD.encode(first_half),
        sealing_secret: BASE64_STANDARD.encode(second_half),
    })
}

#[cfg(test)]
mod tests {
    #[test]
    fn a_card_whose_touch_ran_out_is_asked_again_until_every_declared_card_answered() {
        let answered = DeviceOutcome {
            position: 0,
            assertion: Ok(AssertionOutcome::Secrets {
                secrets: vec!["first".to_owned()],
            }),
        };
        let missed = DeviceOutcome {
            position: 1,
            assertion: Err(program_error("fido2-assert", &"FIDO_ERR_OPERATION_DENIED")),
        };
        let outcomes = [answered.clone(), missed];
        let coordinator = CardReach::Everywhere;

        let declared_two = repeated_positions(
            CardGathering::Collection { card_count: 2 },
            coordinator,
            &outcomes,
        );
        let declared_single = repeated_positions(
            CardGathering::Collection { card_count: 1 },
            coordinator,
            &outcomes,
        );
        let race = repeated_positions(CardGathering::Race, coordinator, &outcomes);

        assert_eq!(declared_two, vec![1]);
        assert_eq!(declared_single, Vec::<usize>::new());
        assert_eq!(race, Vec::<usize>::new());
    }

    #[test]
    fn a_touch_that_ran_out_reads_as_a_refusal_of_fido2_assert_and_is_asked_again() {
        let ran_out = DeviceOutcome {
            position: 0,
            assertion: Ok(AssertionOutcome::Refusal),
        };
        let without_credential = DeviceOutcome {
            position: 1,
            assertion: Ok(AssertionOutcome::CredentialAbsence),
        };
        let outcomes = [ran_out, without_credential];

        let race = repeated_positions(CardGathering::Race, CardReach::Everywhere, &outcomes);
        let collection = repeated_positions(
            CardGathering::Collection { card_count: 2 },
            CardReach::Everywhere,
            &outcomes,
        );

        assert_eq!(race, vec![0]);
        assert_eq!(collection, vec![0]);
    }

    #[test]
    fn a_location_in_the_race_of_another_machine_asks_its_cards_again_until_the_race_is_decided() {
        let answered = DeviceOutcome {
            position: 0,
            assertion: Ok(AssertionOutcome::Secrets {
                secrets: vec!["first".to_owned()],
            }),
        };
        let ran_out = DeviceOutcome {
            position: 1,
            assertion: Ok(AssertionOutcome::Refusal),
        };
        let outcomes = [answered, ran_out];
        let every_card = CardGathering::Collection { card_count: 0 };

        let location = repeated_positions(every_card, CardReach::Here, &outcomes);
        let coordinator = repeated_positions(every_card, CardReach::Everywhere, &outcomes);
        let race = repeated_positions(CardGathering::Race, CardReach::Here, &outcomes);

        assert_eq!(location, vec![1]);
        assert_eq!(coordinator, Vec::<usize>::new());
        assert_eq!(race, Vec::<usize>::new());
    }

    #[test]
    fn an_outcome_asked_again_replaces_the_former_outcome_of_its_device() {
        let outcome = |position: usize, secret: Option<&str>| DeviceOutcome {
            position,
            assertion: Ok(secret.map_or(AssertionOutcome::Refusal, |text| {
                AssertionOutcome::Secrets {
                    secrets: vec![text.to_owned()],
                }
            })),
        };
        let outcomes = vec![
            outcome(0, Some("first")),
            outcome(1, None),
            outcome(2, None),
        ];
        let renewed = vec![outcome(0, None), outcome(1, Some("third"))];

        let merged = merged_outcomes(outcomes, &[1, 2], renewed);

        assert_eq!(
            merged,
            vec![
                outcome(0, Some("first")),
                outcome(1, None),
                outcome(2, Some("third"))
            ]
        );
    }

    #[test]
    fn the_window_names_the_applet_its_purpose_the_pin_and_the_cards_to_touch() {
        let challenge = CardChallenge {
            relying_party: "oro".to_owned(),
            salt: "AAEC".to_owned(),
        };
        let secret = |gathering| CardRequest::Secret {
            challenge: &challenge,
            absence: CredentialAbsence::Omission,
            gathering,
        };
        let credential = CardRequest::Credential {
            relying_party: "oro",
        };

        let race = notice_text(&secret(CardGathering::Race), 0);
        let collection = notice_text(&secret(CardGathering::Collection { card_count: 2 }), 1);
        let every_plugged = notice_text(&credential, 0);

        assert_eq!(
            race,
            "Touch a blinking card for the disks of oro.\n\nApplet: FIDO2, hmac-secret\nRelying \
             party: oro\nPIN: none\n\nAll other cards stop blinking immediately."
        );
        assert_eq!(
            collection,
            "Touch each of your cards, one after another, for the disks of oro.\n\nApplet: FIDO2, \
             hmac-secret\nRelying party: oro\nPIN: none\nAnswered: 1 of 2\n\nA card that answered \
             stops blinking.\nA card that is still blinking from the PIV step may need a second \
             touch."
        );
        assert_eq!(
            every_plugged,
            "Touch every plugged card, one after another, to create the resident credential of \
             oro.\n\nApplet: FIDO2, resident credential\nRelying party: oro\nAnswered: 0\n\nCards \
             without this credential will then ask for their FIDO2 PIN."
        );
    }
    #[test]
    fn a_forwarded_socket_that_nobody_serves_makes_no_location_of_the_race() {
        let runtime = env::temp_dir().join(format!("cymenixos-race-{}", std::process::id()));
        let live = runtime.join("gnupg-remote/nani");
        let stale = runtime.join("gnupg-remote/oro");
        let creation = fs::create_dir_all(&live).and_then(|()| fs::create_dir_all(&stale));
        let listener = std::os::unix::net::UnixListener::bind(live.join("S.gpg-agent"));
        let abandoned = std::os::unix::net::UnixListener::bind(stale.join("S.gpg-agent"));
        drop(abandoned);

        let machines = try_read_machines(&runtime);

        drop(listener);
        let removal = fs::remove_dir_all(&runtime);
        assert!(creation.is_ok());
        assert!(removal.is_ok());
        assert_eq!(machines, Ok(vec!["nani".to_owned()]));
    }

    #[test]
    fn a_collection_is_decided_once_every_declared_card_answered_and_not_before() {
        let answer = |position: usize, secret: &str| LocationOutcome {
            position,
            secrets: Ok(vec![secret.to_owned()]),
        };
        let gathering = CardGathering::Collection { card_count: 2 };

        let single = race_decision(gathering, &[answer(0, "first")]);
        let both = race_decision(gathering, &[answer(0, "first"), answer(1, "second")]);
        let unbounded = race_decision(
            CardGathering::Collection { card_count: 0 },
            &[answer(0, "first"), answer(1, "second")],
        );

        assert!(!single);
        assert!(both);
        assert!(!unbounded);
    }

    use super::*;

    #[test]
    fn a_refused_fido2_pin_is_asked_again_and_says_so() {
        let device = CardDevice {
            path: "/dev/hidraw0".to_owned(),
            description: "YubiKey".to_owned(),
        };

        let first = credential_pin_prompt(&device, "oro", PinRefusal::Absence);
        let again = credential_pin_prompt(&device, "oro", PinRefusal::Presence);

        assert_eq!(
            first,
            "Enter the FIDO2 PIN to create the resident credential of oro.\n\nApplet: \
             FIDO2\nRelying party: oro\nCard: YubiKey at /dev/hidraw0\n\nThen touch the card."
        );
        assert_eq!(
            again,
            "Wrong FIDO2 PIN. Each wrong PIN costs the card a try.\n\nEnter the FIDO2 PIN to \
             create the resident credential of oro.\n\nApplet: FIDO2\nRelying party: oro\nCard: \
             YubiKey at /dev/hidraw0\n\nThen touch the card."
        );
    }

    #[test]
    fn a_challenge_of_one_salt_or_of_two_joined_salts_makes_a_request_of_its_card() {
        let challenge = |salt: String| CardChallenge {
            relying_party: "oro".to_owned(),
            salt,
        };

        let single = try_hmac_request(&challenge(BASE64_STANDARD.encode([1; HALF_BYTES])));
        let joined = try_hmac_request(&challenge(BASE64_STANDARD.encode([1; 2 * HALF_BYTES])));
        let short = try_hmac_request(&challenge(BASE64_STANDARD.encode([1; 16])));

        assert!(single.is_ok());
        assert!(joined.is_ok());
        assert!(short.is_err());
    }

    #[test]
    fn two_salts_join_into_one_salt_of_64_bytes() {
        let salt = BASE64_STANDARD.encode([1; HALF_BYTES]);
        let sealing_salt = BASE64_STANDARD.encode([2; HALF_BYTES]);

        let joined_salts = try_join_salts(&salt, &sealing_salt);

        let expectation = BASE64_STANDARD.encode([[1; HALF_BYTES], [2; HALF_BYTES]].concat());
        assert_eq!(joined_salts, Ok(expectation));
    }

    #[test]
    fn a_salt_that_is_no_32_bytes_joins_nothing() {
        let salt = BASE64_STANDARD.encode([1; 16]);
        let sealing_salt = BASE64_STANDARD.encode([2; HALF_BYTES]);

        let joined_salts = try_join_salts(&salt, &sealing_salt);

        assert!(joined_salts.is_err());
    }

    #[test]
    fn a_secret_of_two_salts_splits_into_both_halves_in_padded_base64_as_the_start_reads_them() {
        let secret = BASE64_STANDARD.encode([[3; HALF_BYTES], [4; HALF_BYTES]].concat());

        let pair = try_split_secret(&secret);

        let expectation = SecretPair {
            secret: "AwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwM=".to_owned(),
            sealing_secret: "BAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQ=".to_owned(),
        };
        assert_eq!(pair, Ok(expectation));
    }

    #[test]
    fn a_secret_of_one_salt_splits_into_nothing() {
        let secret = BASE64_STANDARD.encode([3; HALF_BYTES]);

        let pair = try_split_secret(&secret);

        assert!(pair.is_err());
    }

    fn route_factory(name: &str) -> CardRoute {
        CardRoute {
            name: name.to_owned(),
            program: "ssh".to_owned(),
            arguments: vec![
                "-o".to_owned(),
                "ControlPath=/tmp/image-oro".to_owned(),
                "--".to_owned(),
                format!("root@{name}"),
            ],
        }
    }

    #[test]
    fn a_route_of_a_deployment_joins_the_race_beside_the_cards_here_and_of_every_machine() {
        let locations = card_locations(vec!["amaru".to_owned()], &[route_factory("oro")]);

        let names: Vec<String> = locations.iter().map(ToString::to_string).collect();

        assert_eq!(names, vec!["here", "amaru", "oro"]);
    }

    #[test]
    fn a_route_replaces_the_machine_of_the_same_name_whose_session_it_reaches() {
        let route = route_factory("oro");

        let locations = card_locations(vec!["oro".to_owned()], core::slice::from_ref(&route));

        assert_eq!(
            locations,
            vec![CardLocation::Here, CardLocation::Route { route }]
        );
    }

    #[test]
    fn a_route_runs_the_request_through_its_own_program_and_arguments() {
        let location = CardLocation::Route {
            route: route_factory("oro"),
        };
        let words = vec!["cymenixos".to_owned(), "card".to_owned()];

        let command = remote_command(&location, &words);

        let arguments: Vec<String> = command
            .get_args()
            .map(|argument| argument.to_string_lossy().into_owned())
            .collect();
        assert_eq!(command.get_program(), "ssh");
        assert_eq!(
            arguments,
            vec![
                "-o",
                "ControlPath=/tmp/image-oro",
                "--",
                "root@oro",
                "cymenixos",
                "card"
            ]
        );
    }

    fn outcome_factory(position: usize, secrets: Result<&[&str], &str>) -> LocationOutcome {
        LocationOutcome {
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
    fn a_card_listed_directly_and_through_its_smart_card_reader_is_asked_once() {
        let listing = "/dev/hidraw0: vendor=0x20a0, product=0x42d4 (canokeys.org \
                       CanoKey)\npcsc://slot0: vendor=0x0000, product=0x0000 (00000000) 00 00)\n";
        let reader_alone = "pcsc://slot0: vendor=0x0000, product=0x0000 (00000000) 00 00)\n";

        let direct: Vec<String> = card_devices(listing)
            .iter()
            .map(|device| device.path.clone())
            .collect();
        let reader: Vec<String> = card_devices(reader_alone)
            .iter()
            .map(|device| device.path.clone())
            .collect();

        assert_eq!(direct, vec!["/dev/hidraw0".to_owned()]);
        assert_eq!(reader, vec!["pcsc://slot0".to_owned()]);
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
            gathering: CardGathering::Collection { card_count: 0 },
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

        assert_eq!(gathering, CardGathering::Collection { card_count: 0 });
    }

    #[test]
    fn a_collection_takes_the_secrets_of_every_location_that_answers_in_the_order_of_the_locations()
    {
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
    fn a_remote_request_brings_no_forwarding_of_the_configuration_of_the_account() {
        let words = ["cymenixos".to_owned()];

        let command = remote_command(
            &CardLocation::Machine {
                name: "oro".to_owned(),
            },
            &words,
        );

        let arguments: Vec<String> = command
            .get_args()
            .map(|argument| argument.to_string_lossy().into_owned())
            .collect();
        assert!(
            arguments
                .windows(2)
                .any(|pair| pair == ["-o", "ClearAllForwardings=yes"])
        );
    }

    #[test]
    fn a_remote_request_names_the_machine_after_the_options_and_the_request_as_its_command() {
        let words = ["cymenixos".to_owned(), "card".to_owned()];

        let command = remote_command(
            &CardLocation::Machine {
                name: "nani".to_owned(),
            },
            &words,
        );

        let arguments: Vec<String> = command
            .get_args()
            .map(|argument| argument.to_string_lossy().into_owned())
            .collect();
        assert_eq!(
            arguments.get(10..),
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
    fn the_first_location_whose_cards_answer_wins_the_race() {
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
