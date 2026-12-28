pub mod child_registry;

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
use std::sync::mpsc;

use base64::Engine as _;
use base64::prelude::BASE64_STANDARD;
use fido_device::Device;
use fido_device::HmacRequest;
use rustix::process::Signal;
use rustix::process::kill_current_process_group;
use transition_application::card::race_decision::RaceDecision;
use transition_application::port::card_reader;
use transition_application::port::card_reader::CardChallenge;
use transition_application::port::card_reader::CardGathering;
use transition_application::port::card_reader::CardRoute;
use transition_application::port::card_reader::CredentialAbsence;
use transition_application::port::card_reader::assertion_outcome::AssertionOutcome;
use transition_application::port::card_reader::card_device::CardDevice;
use transition_application::port::card_reader::card_location::CardLocation;
use transition_application::port::card_reader::card_reach::CardReach;
use transition_application::port::card_reader::card_request::CardRequest;
use transition_application::port::card_reader::credential_outcome::CredentialOutcome;
use transition_application::port::card_reader::device_outcome::DeviceOutcome;
use transition_application::port::card_reader::location_answer::LocationAnswer;
use transition_application::port::card_reader::location_outcome::LocationOutcome;
use transition_application::port::card_reader::secret_pair::SecretPair;

use child_registry::ChildRegistry;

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

#[derive(Default)]
pub struct CardReader {
    children: Arc<ChildRegistry>,
}

impl From<()> for CardReader {
    fn from((): ()) -> Self {
        Self::default()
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

fn try_read_report(
    program: &str,
    request: &CardRequest<'_>,
    output: io::Result<Output>,
) -> Result<Vec<String>, Error> {
    let output = output.map_err(|error| program_error(program, &error))?;
    if !output.status.success() {
        return Err(program_error(program, &output.status));
    }
    match *request {
        CardRequest::Credential { relying_party } => Ok(vec![relying_party.to_owned()]),
        CardRequest::Secret { .. } => {
            let report = String::from_utf8_lossy(&output.stdout);
            Ok(reported_secrets(&report))
        }
    }
}

fn location_answer(secrets: Result<Vec<String>, Error>) -> LocationAnswer {
    match secrets {
        Ok(secrets) => LocationAnswer::Secrets { secrets },
        Err(error) => LocationAnswer::Failure {
            description: error.to_string(),
        },
    }
}

fn spawn_remotes(request: &CardRequest<'_>, locations: &[CardLocation]) -> Vec<io::Result<Child>> {
    let words = card_request_words(request);
    locations
        .iter()
        .skip(1)
        .map(|location| {
            remote_command(location, &words)
                .stdin(Stdio::piped())
                .stdout(Stdio::piped())
                .stderr(Stdio::inherit())
                .spawn()
        })
        .collect()
}

fn try_exchange_pin(
    child: &mut Child,
    program: &str,
    input: &str,
    pin: &dyn Fn() -> Option<String>,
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
        let pin = pin().ok_or_else(|| program_error(program, &"no PIN"))?;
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

impl CardReader {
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
        pin: &dyn Fn() -> Option<String>,
    ) -> Result<String, Error> {
        let mut child = Command::new(program)
            .args(arguments)
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::piped())
            .spawn()
            .map_err(|error| program_error(program, &error))?;
        let pid = self.children.insert(&child);
        let exchange = try_exchange_pin(&mut child, program, input, pin);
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

    fn assertion_outcome(&self, device: &CardDevice, request: &HmacRequest) -> AssertionOutcome {
        let card = match Device::try_open(&device.path) {
            Ok(card) => Arc::new(card),
            Err(error) => {
                eprintln!("{device}: {error}");
                return AssertionOutcome::Refusal;
            }
        };
        let answer = match self.children.insert_device(&card) {
            RaceDecision::Open => card.try_read_hmac_secrets(request),
            RaceDecision::Closed => {
                self.children.remove_device(&card);
                return AssertionOutcome::Refusal;
            }
        };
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
}

impl CardReader {
    fn stop_locations(&self, outcomes: &[LocationOutcome], inputs: &mut [Option<ChildStdin>]) {
        let finished_positions: Vec<usize> =
            outcomes.iter().map(|outcome| outcome.position).collect();
        if !finished_positions.contains(&0) {
            self.children.stop_children();
        }
        for (position, input) in inputs.iter_mut().enumerate() {
            if !finished_positions.contains(&position) {
                input.take();
            }
        }
    }
}

impl card_reader::CardReader for CardReader {
    type Error = Error;

    fn try_open_race(
        &self,
        reach: CardReach,
        request: &CardRequest<'_>,
        routes: &[CardRoute],
    ) -> Result<Vec<CardLocation>, Self::Error> {
        if let CardRequest::Secret { challenge, .. } = request {
            try_hmac_request(challenge)?;
        }
        if reach == CardReach::Here {
            watch_input(&self.children);
        }
        self.children.open_race();
        if reach == CardReach::Here {
            return Ok(vec![CardLocation::Here]);
        }
        let locations = try_read_locations(routes)?;
        if locations.len() > 1 {
            for word in &card_request_words(request) {
                try_check_shell_word(word)?;
            }
        }
        Ok(locations)
    }

    fn try_ask_locations(
        &self,
        request: &CardRequest<'_>,
        locations: &[CardLocation],
        local_answer: &(dyn Fn() -> LocationAnswer + Sync),
        decision: &dyn Fn(&[LocationOutcome]) -> RaceDecision,
    ) -> Result<Vec<LocationOutcome>, Self::Error> {
        let (sender, receiver) = mpsc::channel();
        let mut outcomes = Vec::new();
        std::thread::scope(|scope| {
            let mut handles = Vec::new();
            let mut inputs: Vec<Option<ChildStdin>> = vec![None];
            let remotes = spawn_remotes(request, locations);
            let local_sender = sender.clone();
            handles.push(scope.spawn(move || {
                let outcome = LocationOutcome {
                    position: 0,
                    answer: local_answer(),
                };
                local_sender
                    .send(outcome)
                    .map_err(|error| program_error("fido2", &error))
            }));
            for ((position, location), mut remote) in
                locations.iter().enumerate().skip(1).zip(remotes)
            {
                let remote_sender = sender.clone();
                inputs.push(remote.as_mut().ok().and_then(|child| child.stdin.take()));
                handles.push(scope.spawn(move || {
                    let program = format!("ssh {location}");
                    let output = remote.and_then(Child::wait_with_output);
                    let answer = location_answer(try_read_report(&program, request, output));
                    remote_sender
                        .send(LocationOutcome { position, answer })
                        .map_err(|error| program_error("fido2", &error))
                }));
            }
            drop(sender);
            let mut race = RaceDecision::Open;
            for outcome in &receiver {
                outcomes.push(outcome);
                if race == RaceDecision::Closed {
                    continue;
                }
                race = decision(&outcomes);
                if race == RaceDecision::Closed {
                    self.stop_locations(&outcomes, &mut inputs);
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

    fn try_list_devices(&self) -> Result<Vec<CardDevice>, Self::Error> {
        let listing = self.try_run("fido2-token", &["-L"], "")?;
        Ok(card_devices(&listing))
    }

    fn try_ask_devices(
        &self,
        devices: &[CardDevice],
        challenge: &CardChallenge,
        decision: &dyn Fn(&[DeviceOutcome]) -> RaceDecision,
    ) -> Result<Vec<DeviceOutcome>, Self::Error> {
        let request = &try_hmac_request(challenge)?;
        let (sender, receiver) = mpsc::channel();
        let mut outcomes = Vec::new();
        std::thread::scope(|scope| {
            let mut handles = Vec::new();
            for (position, device) in devices.iter().enumerate() {
                let device_sender = sender.clone();
                handles.push(scope.spawn(move || {
                    let assertion = self.assertion_outcome(device, request);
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
            let mut race = RaceDecision::Open;
            for outcome in &receiver {
                outcomes.push(outcome);
                let latest_decision = decision(&outcomes);
                if race == RaceDecision::Open && latest_decision == RaceDecision::Closed {
                    race = RaceDecision::Closed;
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

    fn try_make_device_credential(
        &self,
        device: &CardDevice,
        relying_party: &str,
        pin: &dyn Fn() -> Option<String>,
    ) -> Result<CredentialOutcome, Self::Error> {
        let input =
            format!("{CLIENT_DATA_HASH}\n{relying_party}\n{USER_NAME}\n{USER_IDENTIFIER}\n");
        let arguments = ["-M", "-r", "-h", device.path.as_str()];
        if terminal_presence() {
            self.try_run("fido2-cred", &arguments, &input)?;
            return Ok(CredentialOutcome::Creation);
        }
        match self.try_run_with_pin("fido2-cred", &arguments, &input, pin) {
            Ok(_) => Ok(CredentialOutcome::Creation),
            Err(error) if error.description.contains(PIN_REFUSAL_ERROR) => {
                Ok(CredentialOutcome::PinRefusal)
            }
            Err(error) => Err(error),
        }
    }

    fn try_join_salts(&self, salt: &str, sealing_salt: &str) -> Result<String, Self::Error> {
        try_join_salts(salt, sealing_salt)
    }

    fn try_split_secret(&self, secret: &str) -> Result<SecretPair, Self::Error> {
        try_split_secret(secret)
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

    use super::*;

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
}
