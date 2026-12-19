mod address_family;
mod closure_server;
mod configuration_reach;
mod error;
mod host_settings;
mod output_relay;
mod resolved_host;
mod seed_archive;
mod socket_forwarding;
mod switch_forwarding;

use core::cell::Cell;
use core::cell::RefCell;
use std::collections::BTreeMap;
use std::env;
use std::fs;
use std::fs::File;
use std::io;
use std::io::Write;
use std::net::IpAddr;
use std::net::ToSocketAddrs as _;
use std::os::unix::fs::FileTypeExt as _;
use std::os::unix::fs::PermissionsExt as _;
use std::os::unix::net::UnixStream;
use std::path::Path;
use std::path::PathBuf;
use std::process::Command;
use std::process::Stdio;
use std::thread;
use std::time::Duration;
use std::time::Instant;

use transition_application::port::card_reader::CardRoute;
use transition_application::port::remote_host;
use transition_application::port::remote_host::DeploymentPreparation;
use transition_application::port::remote_host::ImagePresence;
use transition_application::port::remote_host::InstallationPassphrase;
use transition_application::port::remote_host::RemoteAddress;
use transition_application::port::remote_host::RemoteInstallation;
use transition_application::storage::secret_placement::SecretPlacement;
use transition_application::window_heading::HEADING_VARIABLE;
use transition_application::window_heading::STEP_VARIABLE;

use closure_server::ClosureServer;
use closure_server::serving::ClosureServing;
use configuration_reach::ConfigurationReach;
pub use error::Error;
use error::parts::ErrorParts;
use host_settings::host_settings;
use resolved_host::ResolvedHost;
use socket_forwarding::CARD_RUNTIME_DIRECTORY;
use socket_forwarding::SocketForwarding;
use switch_forwarding::SwitchForwarding;
use switch_forwarding::parts::SwitchForwardingParts;

const ADMISSION_COMMAND: &str = "cymenixos accept";
const DEPLOYMENT_DIRECTORY: &str = "/run/cymenixos/deployment";
const DEPARTURE_BOUND: Duration = Duration::from_secs(120);
const POWER_OFF_PAUSE: Duration = Duration::from_secs(15);
const ARRIVAL_BOUND: Duration = Duration::from_secs(600);
const ENDPOINT_BOUND: Duration = Duration::from_mins(15);
const SYSTEM_BOUND: Duration = Duration::from_mins(5);
const ATTEMPT_PAUSE: Duration = Duration::from_secs(2);
const SCAN_ATTEMPTS: u32 = 3;
const CHALLENGE_FILE: &str = "/run/cymenixos/unlocking.challenge";
const UNLOCK_PROGRAM: &str = "/bin/unlock";
const PRIVATE_MODE: u32 = 0o700;
const CARD_SOCKET_VARIABLE: &str = "PCSCLITE_CSOCK_NAME";
const CARD_SOCKET_DEFAULT: &str = "/run/pcscd/pcscd.comm";
const CARD_SOCKET: &str = "/run/cymenixos/deployment/card.socket";
const ROOT_ACCOUNT: &str = "root";
const GENERATION_FILE: &str = "generation";
const START_FILE: &str = "start";
const START_CLOSURE_DIRECTORY: &str = "start-closure";
const HOST_NAME_FILE: &str = "host-name";
const HOST_KEY_PATH_FILE: &str = "host-key-path";
const SSH_PORT: u16 = 22;
const START_CARD_SOCKET: &str = "card.socket";
const START_AGENT_SOCKET: &str = "agent.socket";
const AGENT_SOCKET_VARIABLE: &str = "CARD_AGENT_SOCKET";
const FIRMWARE_MEASUREMENTS: &str = "/sys/kernel/security/tpm0/binary_bios_measurements";
const GENERATION_PATH: &str = "/run/cymenixos/current_generation";
const RUNTIME_VARIABLE: &str = "XDG_RUNTIME_DIR";
const AGENT_SOCKET: &str = "gnupg/S.gpg-agent";
const FORWARDED_CARD_DIRECTORY: &str = "p11-kit-remote";
const FORWARDED_CARD_SOCKET: &str = "pkcs11";
const FORWARDED_AGENT_DIRECTORY: &str = "gnupg-remote";
const FORWARDED_AGENT_SOCKET: &str = "S.gpg-agent";
const IMAGE_CARD_SOCKET: &str = "/run/user/0/p11-kit/pkcs11";
const ABSENCE_QUERY: &str =
    "while IFS= read -r path; do [ -e \"$path\" ] || printf '%s\\n' \"$path\"; done";
const IMAGE_AGENT_SOCKET: &str = "/run/cymenixos/deployment/card-agent.socket";
const CLOSURE_SOCKET: &str = "/run/cymenixos/deployment/closure.socket";
const DECLARATION_FILE: &str = "storage.json";
const PREPARATION_EXTRACTION: &str = "unshare --mount sh -c \
    '{ ! mountpoint -q /nix/store || mount -o remount,bind,rw /nix/store; } && tar -x -C /'";
const PROGRAM_LINK: &str = "cymenixos";
const HOST_NAME_PATH: &str = "/etc/hostname";

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
enum HostKind {
    Source,
    Image,
    Endpoint,
    Machine,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
enum CardAccess {
    Forwarded,
    Absent,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
enum SourceHost {
    RunningSystem,
    OlderImage,
}

#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub struct RemoteHost {
    known_hosts_directory: PathBuf,
    card_socket: PathBuf,
    source_account: String,
    source_host: Cell<SourceHost>,
    resolved_addresses: RefCell<BTreeMap<RemoteAddress, ResolvedHost>>,
    answering_addresses: RefCell<BTreeMap<RemoteAddress, IpAddr>>,
    image_names: RefCell<BTreeMap<RemoteAddress, String>>,
    configuration_reach: ConfigurationReach,
    host_settings: RefCell<BTreeMap<String, Vec<String>>>,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct RemoteHostParts {
    pub source_account: String,
}

impl Default for RemoteHost {
    fn default() -> Self {
        let known_hosts_directory = env::temp_dir().join("cymenixos").join("deployment");
        let card_socket = env::var_os(CARD_SOCKET_VARIABLE)
            .map_or_else(|| PathBuf::from(CARD_SOCKET_DEFAULT), PathBuf::from);
        Self {
            known_hosts_directory,
            card_socket,
            source_account: ROOT_ACCOUNT.to_owned(),
            source_host: Cell::new(SourceHost::RunningSystem),
            resolved_addresses: RefCell::new(BTreeMap::new()),
            answering_addresses: RefCell::new(BTreeMap::new()),
            image_names: RefCell::new(BTreeMap::new()),
            configuration_reach: ConfigurationReach::Account,
            host_settings: RefCell::new(BTreeMap::new()),
        }
    }
}

impl From<RemoteHostParts> for RemoteHost {
    fn from(parts: RemoteHostParts) -> Self {
        let RemoteHostParts { source_account } = parts;
        Self {
            source_account,
            ..Self::default()
        }
    }
}

impl From<()> for RemoteHost {
    fn from((): ()) -> Self {
        Self::default()
    }
}

fn command_error(program: &str, description: &impl ToString) -> Error {
    Error::from(ErrorParts {
        path: program.to_owned(),
        description: description.to_string(),
    })
}

fn try_scan_address(ip_address: IpAddr, port: u16) -> Result<String, String> {
    let output = Command::new("ssh-keyscan")
        .arg("-p")
        .arg(port.to_string())
        .args(["-T", "10", "-t", "ed25519"])
        .arg(ip_address.to_string())
        .stdin(Stdio::null())
        .output()
        .map_err(|error| format!("{ip_address} port {port}: {error}"))?;
    let text = String::from_utf8_lossy(&output.stdout);
    let mut key_lines: Vec<&str> = text
        .lines()
        .filter(|line| !line.is_empty() && !line.starts_with('#'))
        .collect();
    key_lines.sort_unstable();
    if key_lines.is_empty() {
        let report = String::from_utf8_lossy(&output.stderr);
        return Err(format!(
            "{ip_address} port {port} ({}): {}",
            output.status,
            report.trim()
        ));
    }
    Ok(key_lines.join("\n"))
}

fn known_host_line(name: &str, port: u16, public_key: &str) -> String {
    let key = public_key.trim();
    if port == SSH_PORT {
        return format!("{name} {key}\n");
    }
    format!("[{name}]:{port} {key}\n")
}

fn report(event: &str, start: Instant) {
    step_report("deployment", event, start);
}

fn step_report(request: &str, event: &str, start: Instant) {
    let seconds = start.elapsed().as_secs();
    writeln!(
        std::io::stderr(),
        "cymenixos: {request}: {event} ({seconds}s)"
    )
    .ok();
}

fn quoted_word(word: &str) -> String {
    format!("'{}'", word.replace('\'', "'\\''"))
}

fn elevated_command(account: &str, remote_command: &str) -> String {
    if account == ROOT_ACCOUNT {
        return remote_command.to_owned();
    }
    let quoted_command = quoted_word(remote_command);
    format!("sudo -n sh -c {quoted_command}")
}

fn switch_command(generation: &str) -> String {
    let quoted_generation = quoted_word(generation);
    format!("cymenixos switch {quoted_generation}")
}

fn forwarding_directory_command(forwardings: &[SwitchForwarding]) -> String {
    let mut lines = vec![
        "set -e".to_owned(),
        "runtime_directory=\"/run/user/$(id -u)\"".to_owned(),
    ];
    for forwarding in forwardings {
        let directory = forwarding.remote_directory();
        lines.push(format!(
            "mkdir -p -m 0700 \"$runtime_directory/{}\"",
            directory.display()
        ));
    }
    lines.push("printf '%s\\n' \"$runtime_directory\"".to_owned());
    lines.join("; ")
}

fn try_read_forwarded_machines(runtime_directory: &Path) -> Result<Vec<String>, Error> {
    let mut machines = Vec::new();
    for directory_name in [FORWARDED_CARD_DIRECTORY, FORWARDED_AGENT_DIRECTORY] {
        let directory = runtime_directory.join(directory_name);
        let entries = match fs::read_dir(&directory) {
            Ok(entries) => entries.collect::<Result<Vec<_>, _>>(),
            Err(error) if error.kind() == io::ErrorKind::NotFound => Ok(Vec::new()),
            Err(error) => Err(error),
        }
        .map_err(|error| command_error(&directory.display().to_string(), &error))?;
        for entry in entries {
            let name = entry.file_name().to_string_lossy().into_owned();
            if !machines.contains(&name) {
                machines.push(name);
            }
        }
    }
    machines.sort();
    Ok(machines)
}

fn try_read_socket_answer(socket: &Path) -> Result<bool, Error> {
    match UnixStream::connect(socket) {
        Ok(_) => Ok(true),
        Err(error)
            if matches!(
                error.kind(),
                io::ErrorKind::NotFound | io::ErrorKind::ConnectionRefused
            ) =>
        {
            Ok(false)
        }
        Err(error) => Err(command_error(&socket.display().to_string(), &error)),
    }
}

fn try_select_answering_forwardings(
    candidates: &[PathBuf],
    machine_name: &str,
    socket_answer: &dyn Fn(&Path) -> Result<bool, Error>,
) -> Result<Vec<SwitchForwarding>, Error> {
    let mut forwardings = Vec::new();
    for local in candidates {
        if socket_answer(local)? {
            forwardings.push(SwitchForwarding::from(SwitchForwardingParts {
                local,
                machine_name,
            }));
        }
    }
    Ok(forwardings)
}

fn try_find_switch_forwardings(
    runtime_directory: &Path,
    machine_name: &str,
    target_host: &str,
) -> Result<Vec<SwitchForwarding>, Error> {
    let machines = try_read_forwarded_machines(runtime_directory)?;
    let candidates = SwitchForwarding::local_candidates(&machines, target_host);
    let socket_answer = |local: &Path| -> Result<bool, Error> {
        try_read_socket_answer(&runtime_directory.join(local))
    };
    try_select_answering_forwardings(&candidates, machine_name, &socket_answer)
}

fn image_card_leftovers(runtime_directory: &Path, host: &str) -> Vec<PathBuf> {
    let socket = image_card_socket(runtime_directory, host);
    let directory = runtime_directory.join(FORWARDED_CARD_DIRECTORY).join(host);
    vec![socket, directory]
}

fn try_release_image_cards(host: &str) -> Result<(), Error> {
    let Some(runtime_variable) = env::var_os(RUNTIME_VARIABLE) else {
        return Ok(());
    };
    let runtime_directory = PathBuf::from(runtime_variable);
    for leftover in image_card_leftovers(&runtime_directory, host) {
        let removal = if leftover.is_dir() {
            fs::remove_dir(&leftover)
        } else {
            fs::remove_file(&leftover)
        };
        match removal {
            Ok(()) => {}
            Err(error) if error.kind() == io::ErrorKind::NotFound => {}
            Err(error) => return Err(command_error(&leftover.display().to_string(), &error)),
        }
    }
    Ok(())
}

fn try_read_machine_name() -> Result<String, Error> {
    let text = fs::read_to_string(HOST_NAME_PATH)
        .map_err(|error| command_error(HOST_NAME_PATH, &error))?;
    let name = text.trim().to_owned();
    if name.is_empty() {
        return Err(command_error(HOST_NAME_PATH, &"names no machine"));
    }
    Ok(name)
}

fn installation_command(
    installation: &RemoteInstallation,
    card_access: CardAccess,
    agent_access: CardAccess,
    pin_access: CardAccess,
) -> String {
    let mut words = match card_access {
        CardAccess::Forwarded => vec![format!("{CARD_SOCKET_VARIABLE}={CARD_SOCKET}")],
        CardAccess::Absent => Vec::new(),
    };
    match pin_access {
        CardAccess::Forwarded => {
            words.push(format!("{AGENT_SOCKET_VARIABLE}={IMAGE_AGENT_SOCKET}"));
        }
        CardAccess::Absent => {}
    }
    match agent_access {
        CardAccess::Forwarded => {
            words.push(format!("{RUNTIME_VARIABLE}={CARD_RUNTIME_DIRECTORY}"));
        }
        CardAccess::Absent => {}
    }
    if !installation.window_heading.text.is_empty() {
        let heading = quoted_word(&installation.window_heading.text);
        let step = installation.window_heading.step;
        words.push(format!("{HEADING_VARIABLE}={heading}"));
        words.push(format!("{STEP_VARIABLE}={step}"));
    }
    words.extend([
        "cymenixos".to_owned(),
        "install".to_owned(),
        quoted_word(&installation.generation),
        "--closure".to_owned(),
        quoted_word(&installation.closure),
        "--closure-socket".to_owned(),
        CLOSURE_SOCKET.to_owned(),
    ]);
    for serial in &installation.overwrites {
        words.push("--overwrite".to_owned());
        words.push(quoted_word(serial));
    }
    if installation.key_file.is_some() {
        words.push("--key-file".to_owned());
        words.push(format!("{DEPLOYMENT_DIRECTORY}/key"));
    }
    if installation.passphrase.is_some() {
        words.push("--passphrase-file".to_owned());
        words.push(format!("{DEPLOYMENT_DIRECTORY}/passphrase"));
    }
    for (index, secret) in installation.secrets.iter().enumerate() {
        words.push("--secret".to_owned());
        let placement = format!(
            "{DEPLOYMENT_DIRECTORY}/{}:{}",
            secret_name(index),
            secret.target
        );
        words.push(quoted_word(&placement));
    }
    for copy in &installation.copies {
        words.push("--copy".to_owned());
        words.push(quoted_word(&format!("{}:{}", copy.source, copy.target)));
    }
    words.join(" ")
}

fn socket_presence(path: &Path) -> Result<bool, Error> {
    match fs::metadata(path) {
        Ok(metadata) => Ok(metadata.file_type().is_socket()),
        Err(error) if error.kind() == io::ErrorKind::NotFound => Ok(false),
        Err(error) => Err(command_error(&path.display().to_string(), &error)),
    }
}

fn try_find_card_forwardings(runtime_directory: &Path) -> Result<Vec<SocketForwarding>, Error> {
    let mut relatives = vec![PathBuf::from(AGENT_SOCKET)];
    let directory = runtime_directory.join(FORWARDED_CARD_DIRECTORY);
    let entries = match fs::read_dir(&directory) {
        Ok(entries) => entries.collect::<Result<Vec<_>, _>>(),
        Err(error) if error.kind() == io::ErrorKind::NotFound => Ok(Vec::new()),
        Err(error) => Err(error),
    }
    .map_err(|error| command_error(&directory.display().to_string(), &error))?;
    let mut names: Vec<String> = entries
        .iter()
        .map(|entry| entry.file_name().to_string_lossy().into_owned())
        .collect();
    names.sort();
    for name in names {
        relatives.push(
            Path::new(FORWARDED_CARD_DIRECTORY)
                .join(&name)
                .join(FORWARDED_CARD_SOCKET),
        );
        relatives.push(
            Path::new(FORWARDED_AGENT_DIRECTORY)
                .join(&name)
                .join(FORWARDED_AGENT_SOCKET),
        );
    }
    let mut forwardings = Vec::new();
    for relative in relatives {
        let local = runtime_directory.join(&relative);
        if socket_presence(&local)? {
            forwardings.push(SocketForwarding::from(relative.as_path()));
        }
    }
    Ok(forwardings)
}

fn image_card_socket(runtime_directory: &Path, host: &str) -> PathBuf {
    runtime_directory
        .join(FORWARDED_CARD_DIRECTORY)
        .join(host)
        .join(FORWARDED_CARD_SOCKET)
}

fn image_card_forwarding(local_socket: &Path) -> String {
    format!("{}:{IMAGE_CARD_SOCKET}", local_socket.display())
}

fn image_agent_forwarding(local_agent: &Path) -> String {
    format!("{IMAGE_AGENT_SOCKET}:{}", local_agent.display())
}

fn try_prepare_local_socket(socket: &Path) -> Result<(), Error> {
    if let Some(directory) = socket.parent() {
        fs::create_dir_all(directory)
            .and_then(|()| fs::set_permissions(directory, fs::Permissions::from_mode(PRIVATE_MODE)))
            .map_err(|error| command_error(&directory.display().to_string(), &error))?;
    }
    match fs::remove_file(socket) {
        Ok(()) => Ok(()),
        Err(error) if error.kind() == io::ErrorKind::NotFound => Ok(()),
        Err(error) => Err(command_error(&socket.display().to_string(), &error)),
    }
}

fn try_remove_files(files: &[&PathBuf]) -> Result<(), Error> {
    for file in files {
        match fs::remove_file(file) {
            Ok(()) => {}
            Err(error) if error.kind() == io::ErrorKind::NotFound => {}
            Err(error) => return Err(command_error(&file.display().to_string(), &error)),
        }
    }
    Ok(())
}

fn secret_name(index: usize) -> String {
    format!("secret-{index}")
}

fn image_presence(running_generation: &str, expected_generation: &str) -> ImagePresence {
    let running = running_generation.trim();
    let expected = expected_generation.trim();
    let flavor_prefix = format!("{expected}/flavors/");
    if running == expected || running.starts_with(&flavor_prefix) {
        return ImagePresence::Presence;
    }
    ImagePresence::Staleness
}

fn try_query_requisites(paths: &[String]) -> Result<Vec<String>, Error> {
    let output = Command::new("nix-store")
        .args(["--query", "--requisites"])
        .args(paths)
        .stderr(Stdio::inherit())
        .output()
        .map_err(|error| command_error("nix-store", &error))?;
    if !output.status.success() {
        return Err(command_error("nix-store", &output.status));
    }
    let text = String::from_utf8_lossy(&output.stdout);
    Ok(text.lines().map(str::to_owned).collect())
}

fn try_canonical_path(path: &str) -> Result<String, Error> {
    fs::canonicalize(path)
        .map(|canonical| canonical.display().to_string())
        .map_err(|error| command_error(path, &error))
}

fn try_installer_paths(preparation: &DeploymentPreparation) -> Result<Vec<String>, Error> {
    let generation = &preparation.generation;
    let declaration = try_canonical_path(&format!("{generation}/{DECLARATION_FILE}"))?;
    let program = try_canonical_path(&format!("{generation}/{PROGRAM_LINK}"))?;
    try_query_requisites(&[declaration, program])
}

fn standalone_options(options: Vec<String>) -> Vec<String> {
    let mut standalone = Vec::new();
    let mut words = options.into_iter().peekable();
    while let Some(word) = words.next() {
        let control = word == "-o"
            && words
                .peek()
                .is_some_and(|setting| setting.starts_with("Control"));
        if control {
            words.next();
        } else {
            standalone.push(word);
        }
    }
    standalone.extend(["-o".to_owned(), "ControlMaster=no".to_owned()]);
    standalone
}

fn generation_copy_arguments(store: &str, generation: &str) -> Vec<String> {
    [
        "--extra-experimental-features",
        "nix-command",
        "copy",
        "--no-check-sigs",
        "--to",
        store,
        generation,
    ]
    .map(str::to_owned)
    .to_vec()
}

fn try_preparation_paths(preparation: &DeploymentPreparation) -> Result<Vec<String>, Error> {
    let mut paths = vec![preparation.generation.clone()];
    for path in try_installer_paths(preparation)? {
        if !paths.contains(&path) {
            paths.push(path);
        }
    }
    paths.push(preparation.closure.clone());
    Ok(paths)
}

fn start_command(start_program: &str, card_sockets: &[(&str, String)]) -> String {
    let mut words: Vec<String> = card_sockets
        .iter()
        .map(|(variable, path)| format!("{variable}={}", quoted_word(path)))
        .collect();
    words.push(quoted_word(start_program));
    words.push(DEPLOYMENT_DIRECTORY.to_owned());
    words.join(" ")
}

fn import_text(source_host: SourceHost) -> &'static str {
    match source_host {
        SourceHost::OlderImage => {
            "{ [ -w /nix/store ] || umount --lazy /nix/store; } && nix-store --import > /dev/null"
        }
        SourceHost::RunningSystem => "nix-store --import > /dev/null",
    }
}

fn file_presence(path: &str) -> bool {
    let expanded = match (path.strip_prefix("~/"), env::var_os("HOME")) {
        (Some(rest), Some(home)) => PathBuf::from(home).join(rest),
        (Some(_) | None, _) => PathBuf::from(path),
    };
    expanded.exists()
}

impl RemoteHost {
    fn try_send_source_closure(&self, address: &RemoteAddress, closure: &str) -> Result<(), Error> {
        let start = Instant::now();
        let store_paths_file = format!("{closure}/store-paths");
        let store_paths_text = fs::read_to_string(&store_paths_file)
            .map_err(|error| command_error(&store_paths_file, &error))?;
        let mut export = Command::new("nix-store")
            .arg("--export")
            .args(store_paths_text.lines())
            .stdout(Stdio::piped())
            .spawn()
            .map_err(|error| command_error("nix-store", &error))?;
        let export_output = export
            .stdout
            .take()
            .ok_or_else(|| command_error("nix-store", &"no output"))?;
        let import_command = self.source_command(import_text(self.source_host.get()));
        let import_outcome = output_relay::run(
            self.session(address, HostKind::Source)
                .arg(&import_command)
                .stdin(Stdio::from(export_output)),
        )
        .map_err(|error| command_error("ssh", &error))?;
        let export_status = export
            .wait()
            .map_err(|error| command_error("nix-store", &error))?;
        if !export_status.success() {
            return Err(command_error("nix-store", &export_status));
        }
        if !import_outcome.status.success() {
            return Err(command_error(
                "ssh",
                &import_outcome.description(&import_command),
            ));
        }
        report("start program sent", start);
        Ok(())
    }

    fn try_create_control_directory(&self) -> Result<(), Error> {
        fs::create_dir_all(&self.known_hosts_directory).map_err(|error| {
            command_error(&self.known_hosts_directory.display().to_string(), &error)
        })
    }

    fn known_hosts_file(&self, address: &RemoteAddress) -> PathBuf {
        let name = format!("{}-{}", address.host, address.port);
        self.known_hosts_directory.join(name)
    }

    fn session_options(&self, address: &RemoteAddress, kind: HostKind) -> Vec<String> {
        let mut options: Vec<String> = [
            "-p",
            &address.port.to_string(),
            "-o",
            "BatchMode=yes",
            "-o",
            "ConnectTimeout=5",
            "-o",
            "ServerAliveInterval=5",
            "-o",
            "ServerAliveCountMax=6",
        ]
        .iter()
        .map(|&word| word.to_owned())
        .collect();
        let control_name = match kind {
            HostKind::Source => "source-%C",
            HostKind::Image => "image-%C",
            HostKind::Endpoint => "endpoint-%C",
            HostKind::Machine => "machine-%C",
        };
        let control_path = self.known_hosts_directory.join(control_name);
        options.extend([
            "-o".to_owned(),
            "ControlMaster=auto".to_owned(),
            "-o".to_owned(),
            "ControlPersist=300".to_owned(),
            "-o".to_owned(),
            format!("ControlPath={}", control_path.display()),
        ]);
        let maybe_known_hosts = match kind {
            HostKind::Source if self.source_host.get() == SourceHost::OlderImage => {
                Some((self.probe_hosts_file(address), "yes"))
            }
            HostKind::Image if self.image_names.borrow().contains_key(address) => {
                Some((self.known_hosts_file(address), "yes"))
            }
            HostKind::Image => Some((self.known_hosts_file(address), "accept-new")),
            HostKind::Source | HostKind::Endpoint | HostKind::Machine => None,
        };
        if let Some((known_hosts, checking)) = maybe_known_hosts {
            options.extend([
                "-o".to_owned(),
                format!("UserKnownHostsFile={}", known_hosts.display()),
                "-o".to_owned(),
                "GlobalKnownHostsFile=none".to_owned(),
                "-o".to_owned(),
                format!("StrictHostKeyChecking={checking}"),
            ]);
        }
        if kind == HostKind::Machine {
            options.extend([
                "-o".to_owned(),
                "StrictHostKeyChecking=yes".to_owned(),
                "-o".to_owned(),
                "CheckHostIP=no".to_owned(),
                "-o".to_owned(),
                format!("HostKeyAlias={}", address.host),
                "-o".to_owned(),
                "StreamLocalBindUnlink=yes".to_owned(),
            ]);
        }
        if matches!(
            kind,
            HostKind::Endpoint | HostKind::Machine | HostKind::Source
        ) && let Some(answering) = self.maybe_unresolved_answer(address)
        {
            options.extend([
                "-o".to_owned(),
                format!("HostName={answering}"),
                "-o".to_owned(),
                format!("HostKeyAlias={}", address.host),
            ]);
        }
        let host = self.destination_host(address, kind);
        options.extend(self.host_options(&host, address.port));
        options
    }

    fn maybe_unresolved_answer(&self, address: &RemoteAddress) -> Option<IpAddr> {
        let answering = self.answering_addresses.borrow().get(address).copied()?;
        let resolution = (address.host.as_str(), address.port).to_socket_addrs();
        let resolved = resolution.is_ok_and(|mut addresses| addresses.next().is_some());
        if resolved { None } else { Some(answering) }
    }

    fn host_options(&self, host: &str, port: u16) -> Vec<String> {
        if self.configuration_reach == ConfigurationReach::Absence {
            return Vec::new();
        }
        if let Some(settings) = self.host_settings.borrow().get(host) {
            return settings.clone();
        }
        let output = Command::new("ssh")
            .arg("-G")
            .arg("-p")
            .arg(port.to_string())
            .arg(host)
            .stdin(Stdio::null())
            .output();
        let settings = match output {
            Ok(output) if output.status.success() => {
                host_settings(&String::from_utf8_lossy(&output.stdout), &file_presence)
            }
            Ok(_) | Err(_) => return Vec::new(),
        };
        self.host_settings
            .borrow_mut()
            .insert(host.to_owned(), settings.clone());
        settings
    }

    fn destination_host(&self, address: &RemoteAddress, kind: HostKind) -> String {
        let image_name = match kind {
            HostKind::Image => self.image_names.borrow().get(address).cloned(),
            HostKind::Source | HostKind::Endpoint | HostKind::Machine => None,
        };
        image_name.unwrap_or_else(|| address.host.clone())
    }

    fn session_destination(&self, address: &RemoteAddress, kind: HostKind) -> String {
        let account = match kind {
            HostKind::Source => self.source_session_account(),
            HostKind::Machine => self.source_account.as_str(),
            HostKind::Image | HostKind::Endpoint => ROOT_ACCOUNT,
        };
        let host = self.destination_host(address, kind);
        format!("{account}@{host}")
    }

    fn try_forward_image_socket(
        &self,
        address: &RemoteAddress,
        direction: &str,
        forwarding: &str,
    ) -> Result<(), Error> {
        let status = Command::new("ssh")
            .args(self.session_options(address, HostKind::Image))
            .args(["-O", "forward", direction, forwarding])
            .arg(self.session_destination(address, HostKind::Image))
            .stdin(Stdio::null())
            .status()
            .map_err(|source| command_error("ssh", &source))?;
        if status.success() {
            return Ok(());
        }
        Err(command_error(
            "ssh",
            &format!("{direction} {forwarding}: {status}"),
        ))
    }

    fn try_send_installation_files(
        &self,
        address: &RemoteAddress,
        installation: &RemoteInstallation,
    ) -> Result<(), Error> {
        if let Some(key_file) = &installation.key_file {
            self.try_send_file(address, key_file, "key")?;
        }
        match &installation.passphrase {
            Some(InstallationPassphrase::File { path }) => {
                self.try_send_file(address, path, "passphrase")?;
            }
            Some(InstallationPassphrase::Keys { text }) => {
                self.try_send_text(address, text, "passphrase")?;
            }
            None => {}
        }
        for (index, secret) in installation.secrets.iter().enumerate() {
            self.try_send_file(address, &secret.source, &secret_name(index))?;
        }
        let measurements_file = self.measurements_file(address);
        if measurements_file.exists() {
            let source = measurements_file.display().to_string();
            self.try_send_file(address, &source, "firmware_measurements")?;
        }
        Ok(())
    }

    fn standalone_session(&self, address: &RemoteAddress, kind: HostKind) -> Command {
        let options = standalone_options(self.session_options(address, kind));
        let mut command = Command::new("ssh");
        command
            .args(options)
            .arg(self.session_destination(address, kind));
        command
    }

    fn session(&self, address: &RemoteAddress, kind: HostKind) -> Command {
        let mut command = Command::new("ssh");
        command
            .args(self.session_options(address, kind))
            .arg(self.session_destination(address, kind));
        command
    }

    fn image_card_route(&self, address: &RemoteAddress, agent_access: CardAccess) -> CardRoute {
        let mut arguments = self.session_options(address, HostKind::Image);
        arguments.push("--".to_owned());
        arguments.push(self.session_destination(address, HostKind::Image));
        match agent_access {
            CardAccess::Forwarded => {
                arguments.push("env".to_owned());
                arguments.push(format!("{AGENT_SOCKET_VARIABLE}={IMAGE_AGENT_SOCKET}"));
            }
            CardAccess::Absent => {}
        }
        CardRoute {
            name: address.host.clone(),
            program: "ssh".to_owned(),
            arguments,
        }
    }

    fn source_session_account(&self) -> &str {
        match self.source_host.get() {
            SourceHost::RunningSystem => self.source_account.as_str(),
            SourceHost::OlderImage => ROOT_ACCOUNT,
        }
    }

    fn source_command(&self, remote_command: &str) -> String {
        elevated_command(self.source_session_account(), remote_command)
    }

    fn switch_session(
        &self,
        address: &RemoteAddress,
        forwarding_arguments: &[String],
        generation: &str,
    ) -> Command {
        let remote_command = elevated_command(&self.source_account, &switch_command(generation));
        let options = standalone_options(self.session_options(address, HostKind::Machine));
        let mut command = Command::new("ssh");
        command
            .args(options)
            .args(["-o", "ExitOnForwardFailure=yes"])
            .args(forwarding_arguments)
            .arg(self.session_destination(address, HostKind::Machine))
            .arg(remote_command)
            .stdin(Stdio::null());
        command
    }

    fn try_prepare_forwarding_directories(
        &self,
        address: &RemoteAddress,
        forwardings: &[SwitchForwarding],
    ) -> Result<PathBuf, Error> {
        let remote_command = forwarding_directory_command(forwardings);
        let output = self
            .session(address, HostKind::Machine)
            .arg(&remote_command)
            .stdin(Stdio::null())
            .stderr(Stdio::inherit())
            .output()
            .map_err(|error| command_error("ssh", &error))?;
        if !output.status.success() {
            return Err(command_error(
                "ssh",
                &format!("{remote_command}: {}", output.status),
            ));
        }
        let runtime_text = String::from_utf8_lossy(&output.stdout).trim().to_owned();
        if runtime_text.is_empty() {
            return Err(command_error("ssh", &"the host names no runtime directory"));
        }
        Ok(PathBuf::from(runtime_text))
    }

    fn try_run(
        &self,
        address: &RemoteAddress,
        kind: HostKind,
        remote_command: &str,
        input: Stdio,
    ) -> Result<(), Error> {
        self.try_create_control_directory()?;
        let outcome =
            output_relay::run(self.session(address, kind).arg(remote_command).stdin(input))
                .map_err(|source| command_error("ssh", &source))?;
        if outcome.status.success() {
            return Ok(());
        }
        Err(command_error("ssh", &outcome.description(remote_command)))
    }

    fn try_absent_paths(
        &self,
        address: &RemoteAddress,
        paths: &[String],
    ) -> Result<Vec<String>, Error> {
        let mut query = self
            .session(address, HostKind::Image)
            .arg(ABSENCE_QUERY)
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(Stdio::piped())
            .spawn()
            .map_err(|error| command_error("ssh", &error))?;
        let mut path_lines = query
            .stdin
            .take()
            .ok_or_else(|| command_error("ssh", &"no input"))?;
        let listing = paths.join("\n") + "\n";
        path_lines
            .write_all(listing.as_bytes())
            .map_err(|error| command_error("ssh", &error))?;
        drop(path_lines);
        let output = query
            .wait_with_output()
            .map_err(|error| command_error("ssh", &error))?;
        if !output.status.success() {
            let refusal = String::from_utf8_lossy(&output.stderr);
            return Err(command_error(
                "ssh",
                &format!("{}: {refusal}", output.status),
            ));
        }
        let text = String::from_utf8_lossy(&output.stdout);
        Ok(text.lines().map(str::to_owned).collect())
    }

    fn probe_hosts_file(&self, address: &RemoteAddress) -> PathBuf {
        let name = format!("{}-{}-probe-hosts", address.host, address.port);
        self.known_hosts_directory.join(name)
    }

    fn closure_socket_file(&self, address: &RemoteAddress) -> PathBuf {
        let name = format!("{}-{}-closure.socket", address.host, address.port);
        self.known_hosts_directory.join(name)
    }

    fn measurements_file(&self, address: &RemoteAddress) -> PathBuf {
        let name = format!("{}-{}-firmware-measurements", address.host, address.port);
        self.known_hosts_directory.join(name)
    }

    fn try_keep_firmware_measurements(&self, address: &RemoteAddress) -> Result<(), Error> {
        self.try_create_control_directory()?;
        let measurements_file = self.measurements_file(address);
        let reading = format!(
            "if [ -e /sys/kernel/security/tpm0 ] || mount -t securityfs securityfs \
             /sys/kernel/security; then cat {FIRMWARE_MEASUREMENTS}; fi"
        );
        let output = self
            .session(address, HostKind::Source)
            .arg(self.source_command(&reading))
            .stdin(Stdio::null())
            .output()
            .map_err(|error| command_error("ssh", &error))?;
        if output.status.success() && !output.stdout.is_empty() {
            fs::write(&measurements_file, &output.stdout)
                .map_err(|error| command_error(&measurements_file.display().to_string(), &error))?;
        } else if measurements_file.exists() {
            fs::remove_file(&measurements_file)
                .map_err(|error| command_error(&measurements_file.display().to_string(), &error))?;
        }
        Ok(())
    }

    fn source_keys_file(&self, address: &RemoteAddress) -> PathBuf {
        let name = format!("{}-{}-source-keys", address.host, address.port);
        self.known_hosts_directory.join(name)
    }

    fn expected_generation_file(&self, address: &RemoteAddress) -> PathBuf {
        let name = format!("{}-{}-expected-generation", address.host, address.port);
        self.known_hosts_directory.join(name)
    }

    fn try_check_started_generation(&self, address: &RemoteAddress) -> Result<(), Error> {
        let expected_file = self.expected_generation_file(address);
        let expected_generation = fs::read_to_string(&expected_file)
            .map_err(|error| command_error(&expected_file.display().to_string(), &error))?;
        let output = self
            .session(address, HostKind::Image)
            .arg(format!("cat {GENERATION_PATH}"))
            .stdin(Stdio::null())
            .output()
            .map_err(|error| command_error("ssh", &error))?;
        let running_generation = String::from_utf8_lossy(&output.stdout);
        if image_presence(&running_generation, &expected_generation) == ImagePresence::Presence {
            return Ok(());
        }
        Err(command_error(
            "start",
            &format!(
                "the machine started {} instead of the system in memory {}, so its running \
                 system restarted into itself; nothing was installed",
                running_generation.trim(),
                expected_generation.trim()
            ),
        ))
    }

    fn try_resolve_address(&self, address: &RemoteAddress) -> Result<ResolvedHost, Error> {
        if let Some(resolved) = self.resolved_addresses.borrow().get(address) {
            return Ok(resolved.clone());
        }
        let output = Command::new("ssh")
            .arg("-G")
            .arg("-p")
            .arg(address.port.to_string())
            .arg(&address.host)
            .stdin(Stdio::null())
            .output()
            .map_err(|error| command_error("ssh -G", &error))?;
        if !output.status.success() {
            let report = String::from_utf8_lossy(&output.stderr);
            return Err(command_error(
                "ssh -G",
                &format!("{} ({}): {}", address.host, output.status, report.trim()),
            ));
        }
        let configuration = String::from_utf8_lossy(&output.stdout);
        let resolved = ResolvedHost::from_configuration(&configuration, address);
        self.resolved_addresses
            .borrow_mut()
            .insert(address.clone(), resolved.clone());
        Ok(resolved)
    }

    fn try_scan_keys(&self, stated: &RemoteAddress) -> Result<String, Error> {
        let resolved = self.try_resolve_address(stated)?;
        let socket_addresses = (resolved.host.as_str(), resolved.port)
            .to_socket_addrs()
            .map_err(|error| {
                command_error("ssh-keyscan", &format!("{}: {error}", resolved.host))
            })?;
        let mut addresses: Vec<IpAddr> = Vec::new();
        for socket_address in socket_addresses {
            let ip_address = socket_address.ip();
            if resolved.family.admission(&ip_address) && !addresses.contains(&ip_address) {
                addresses.push(ip_address);
            }
        }
        let maybe_answering = self.answering_addresses.borrow().get(stated).copied();
        if let Some(answering) = maybe_answering
            && let Some(position) = addresses.iter().position(|address| *address == answering)
        {
            let preferred = addresses.remove(position);
            addresses.insert(0, preferred);
        }
        let mut reports = Vec::new();
        for ip_address in addresses {
            match try_scan_address(ip_address, resolved.port) {
                Ok(keys) => {
                    self.answering_addresses
                        .borrow_mut()
                        .insert(stated.clone(), ip_address);
                    return Ok(keys);
                }
                Err(report) => reports.push(report),
            }
        }
        if reports.is_empty() {
            reports.push(format!("{} has no address of its family", resolved.host));
        }
        Err(command_error(
            "ssh-keyscan",
            &format!("no host key: {}", reports.join("; ")),
        ))
    }

    fn host_keys(&self, address: &RemoteAddress) -> Option<String> {
        self.try_scan_keys(address).ok()
    }

    fn try_seed_host_key(
        &self,
        address: &RemoteAddress,
        image_directory: &Path,
    ) -> Result<(), Error> {
        let name_file = image_directory.join(HOST_NAME_FILE);
        let image_name = fs::read_to_string(&name_file)
            .map_err(|error| command_error(&name_file.display().to_string(), &error))?;
        let path_file = image_directory.join(HOST_KEY_PATH_FILE);
        let host_key_path = fs::read_to_string(&path_file)
            .map_err(|error| command_error(&path_file.display().to_string(), &error))?;
        let key_name = format!("{}-{}-image-host-key", address.host, address.port);
        let private_file = self.known_hosts_directory.join(key_name);
        let public_file = public_key_file(&private_file);
        let key_files = [&private_file, &public_file];
        try_remove_files(&key_files)?;
        let generation = Command::new("ssh-keygen")
            .args(["-q", "-t", "ed25519", "-N", "", "-C", ""])
            .arg("-f")
            .arg(&private_file)
            .stdin(Stdio::null())
            .output()
            .map_err(|error| command_error("ssh-keygen", &error))?;
        let private_key = fs::read(&private_file);
        let public_key = fs::read_to_string(&public_file);
        try_remove_files(&key_files)?;
        if !generation.status.success() {
            let report = String::from_utf8_lossy(&generation.stderr);
            return Err(command_error("ssh-keygen", &report.trim()));
        }
        let private_key = private_key
            .map_err(|error| command_error(&private_file.display().to_string(), &error))?;
        let public_key = public_key
            .map_err(|error| command_error(&public_file.display().to_string(), &error))?;
        let placement = SecretPlacement {
            source: private_file.display().to_string(),
            target: host_key_path.trim().to_owned(),
        };
        let archive = seed_archive::archive(&[(placement, private_key)]);
        let remote_command = format!(
            "umask 077 && mkdir -p {DEPLOYMENT_DIRECTORY} && cat >> {DEPLOYMENT_DIRECTORY}/seed"
        );
        let elevated_command = self.source_command(&remote_command);
        let mut child = output_relay::spawn(
            self.session(address, HostKind::Source)
                .arg(&elevated_command)
                .stdin(Stdio::piped()),
        )
        .map_err(|error| command_error("ssh", &error))?;
        if let Some(mut input) = child.stdin.take() {
            input
                .write_all(&archive)
                .map_err(|error| command_error("ssh", &error))?;
        }
        let outcome = output_relay::wait(child).map_err(|error| command_error("ssh", &error))?;
        if !outcome.status.success() {
            return Err(command_error(
                "ssh",
                &outcome.description(&elevated_command),
            ));
        }
        let image_name = image_name.trim().to_owned();
        let known_hosts = self.known_hosts_file(address);
        let line = known_host_line(&image_name, address.port, &public_key);
        fs::write(&known_hosts, line)
            .map_err(|error| command_error(&known_hosts.display().to_string(), &error))?;
        self.image_names
            .borrow_mut()
            .insert(address.clone(), image_name);
        Ok(())
    }

    fn try_reach_image(&self, address: &RemoteAddress) -> Result<(), String> {
        self.try_create_control_directory()
            .map_err(|error| error.to_string())?;
        let output = self
            .session(address, HostKind::Image)
            .arg("true")
            .stdin(Stdio::null())
            .output()
            .map_err(|error| error.to_string())?;
        if output.status.success() {
            return Ok(());
        }
        let report = String::from_utf8_lossy(&output.stderr);
        Err(format!("{}: {}", output.status, report.trim()))
    }

    fn try_create_forwarding_directories(
        &self,
        address: &RemoteAddress,
        forwardings: &[SocketForwarding],
    ) -> Result<(), Error> {
        let mut words = vec![
            "install".to_owned(),
            "--directory".to_owned(),
            "--mode".to_owned(),
            "0700".to_owned(),
        ];
        for forwarding in forwardings {
            words.push(quoted_word(forwarding.remote_directory()));
        }
        let mut removal = vec!["rm".to_owned(), "--force".to_owned()];
        for forwarding in forwardings {
            removal.push(quoted_word(forwarding.remote()));
        }
        let creation = words.join(" ");
        self.try_run(address, HostKind::Image, &creation, Stdio::null())?;
        let removal_command = removal.join(" ");
        self.try_run(address, HostKind::Image, &removal_command, Stdio::null())
    }

    fn try_send_file(
        &self,
        address: &RemoteAddress,
        source: &str,
        target_name: &str,
    ) -> Result<(), Error> {
        let file = File::open(source).map_err(|error| command_error(source, &error))?;
        let remote_command = format!(
            "umask 077 && mkdir -p {DEPLOYMENT_DIRECTORY} && \
             cat > {DEPLOYMENT_DIRECTORY}/{target_name}"
        );
        self.try_run(address, HostKind::Image, &remote_command, Stdio::from(file))
    }

    fn try_send_text(
        &self,
        address: &RemoteAddress,
        text: &str,
        target_name: &str,
    ) -> Result<(), Error> {
        self.try_create_control_directory()?;
        let remote_command = format!(
            "umask 077 && mkdir -p {DEPLOYMENT_DIRECTORY} && \
             cat > {DEPLOYMENT_DIRECTORY}/{target_name}"
        );
        let mut child = output_relay::spawn(
            self.session(address, HostKind::Image)
                .arg(&remote_command)
                .stdin(Stdio::piped()),
        )
        .map_err(|error| command_error("ssh", &error))?;
        if let Some(mut input) = child.stdin.take() {
            input
                .write_all(text.as_bytes())
                .map_err(|error| command_error("ssh", &error))?;
        }
        let outcome = output_relay::wait(child).map_err(|error| command_error("ssh", &error))?;
        if !outcome.status.success() {
            return Err(command_error("ssh", &outcome.description(&remote_command)));
        }
        Ok(())
    }
}

impl remote_host::RemoteHost for RemoteHost {
    type Error = Error;

    fn try_read_image_presence(
        &self,
        address: &RemoteAddress,
        image: &str,
    ) -> Result<ImagePresence, Self::Error> {
        let generation_file = Path::new(image).with_file_name(GENERATION_FILE);
        let Ok(expected_generation) = fs::read_to_string(&generation_file) else {
            return Ok(ImagePresence::Absence);
        };
        self.try_create_control_directory()?;
        let probe_hosts = self.probe_hosts_file(address);
        if probe_hosts.exists() {
            fs::remove_file(&probe_hosts)
                .map_err(|error| command_error(&probe_hosts.display().to_string(), &error))?;
        }
        let output = Command::new("ssh")
            .arg("-p")
            .arg(address.port.to_string())
            .args(["-o", "BatchMode=yes", "-o", "ConnectTimeout=5"])
            .arg("-o")
            .arg(format!("UserKnownHostsFile={}", probe_hosts.display()))
            .args(["-o", "GlobalKnownHostsFile=none"])
            .args(["-o", "StrictHostKeyChecking=accept-new"])
            .args(self.host_options(&address.host, address.port))
            .arg(format!("{ROOT_ACCOUNT}@{}", address.host))
            .arg(format!("cat {GENERATION_PATH}"))
            .stdin(Stdio::null())
            .output()
            .map_err(|error| command_error("ssh", &error))?;
        if !output.status.success() {
            if probe_hosts.exists() {
                fs::remove_file(&probe_hosts)
                    .map_err(|error| command_error(&probe_hosts.display().to_string(), &error))?;
            }
            return Ok(ImagePresence::Absence);
        }
        let running_generation = String::from_utf8_lossy(&output.stdout);
        let presence = image_presence(&running_generation, &expected_generation);
        if presence == ImagePresence::Presence {
            let known_hosts = self.known_hosts_file(address);
            fs::rename(&probe_hosts, &known_hosts)
                .map_err(|error| command_error(&known_hosts.display().to_string(), &error))?;
            return Ok(ImagePresence::Presence);
        }
        self.source_host.set(SourceHost::OlderImage);
        Ok(ImagePresence::Staleness)
    }

    fn try_send_image(&self, address: &RemoteAddress, image: &str) -> Result<(), Self::Error> {
        let start = Instant::now();
        self.try_create_control_directory()?;
        let file = File::open(image).map_err(|error| command_error(image, &error))?;
        let remote_command = format!(
            "mkdir -p {DEPLOYMENT_DIRECTORY} && \
             rm -f {DEPLOYMENT_DIRECTORY}/seed {DEPLOYMENT_DIRECTORY}/initrd-seeded && \
             tar -x -C {DEPLOYMENT_DIRECTORY}"
        );
        let elevated_command = self.source_command(&remote_command);
        self.try_run(
            address,
            HostKind::Source,
            &elevated_command,
            Stdio::from(file),
        )?;
        report("image sent", start);
        Ok(())
    }

    fn try_send_image_secrets(
        &self,
        address: &RemoteAddress,
        secrets: &[SecretPlacement],
    ) -> Result<(), Self::Error> {
        self.try_create_control_directory()?;
        let mut contents = Vec::new();
        for secret in secrets {
            let bytes =
                fs::read(&secret.source).map_err(|error| command_error(&secret.source, &error))?;
            contents.push((secret.clone(), bytes));
        }
        let archive = seed_archive::archive(&contents);
        let remote_command = format!(
            "umask 077 && mkdir -p {DEPLOYMENT_DIRECTORY} && cat > {DEPLOYMENT_DIRECTORY}/seed"
        );
        let elevated_command = self.source_command(&remote_command);
        let mut child = output_relay::spawn(
            self.session(address, HostKind::Source)
                .arg(&elevated_command)
                .stdin(Stdio::piped()),
        )
        .map_err(|error| command_error("ssh", &error))?;
        if let Some(mut input) = child.stdin.take() {
            input
                .write_all(&archive)
                .map_err(|error| command_error("ssh", &error))?;
        }
        let outcome = output_relay::wait(child).map_err(|error| command_error("ssh", &error))?;
        if !outcome.status.success() {
            return Err(command_error(
                "ssh",
                &outcome.description(&elevated_command),
            ));
        }
        Ok(())
    }

    fn try_start_image(&self, address: &RemoteAddress, image: &str) -> Result<(), Self::Error> {
        let known_hosts = self.known_hosts_file(address);
        self.try_create_control_directory()?;
        if known_hosts.exists() {
            fs::remove_file(&known_hosts)
                .map_err(|error| command_error(&known_hosts.display().to_string(), &error))?;
        }
        let mut scan = self.try_scan_keys(address);
        for _ in 1..SCAN_ATTEMPTS {
            if scan.is_ok() {
                break;
            }
            thread::sleep(ATTEMPT_PAUSE);
            scan = self.try_scan_keys(address);
        }
        let source_keys = scan?;
        let source_keys_file = self.source_keys_file(address);
        fs::write(&source_keys_file, source_keys)
            .map_err(|error| command_error(&source_keys_file.display().to_string(), &error))?;
        self.try_keep_firmware_measurements(address)?;
        let image_directory = Path::new(image)
            .parent()
            .ok_or_else(|| command_error(image, &"no directory"))?;
        let generation_file = image_directory.join(GENERATION_FILE);
        let expected_generation = fs::read_to_string(&generation_file)
            .map_err(|error| command_error(&generation_file.display().to_string(), &error))?;
        let expected_file = self.expected_generation_file(address);
        fs::write(&expected_file, expected_generation)
            .map_err(|error| command_error(&expected_file.display().to_string(), &error))?;
        self.try_seed_host_key(address, image_directory)?;
        let start_file = image_directory.join(START_FILE);
        let start_program = fs::read_to_string(&start_file)
            .map_err(|error| command_error(&start_file.display().to_string(), &error))?;
        let start_closure = image_directory.join(START_CLOSURE_DIRECTORY);
        let start_closure_text = fs::canonicalize(&start_closure)
            .map_err(|error| command_error(&start_closure.display().to_string(), &error))?
            .display()
            .to_string();
        self.try_send_source_closure(address, &start_closure_text)?;
        let forwarding_directory = format!("/tmp/cymenixos-deployment-{}", address.port);
        let mut session = self.session(address, HostKind::Source);
        let mut card_sockets = Vec::new();
        let runtime_directory = env::var_os(RUNTIME_VARIABLE).map(PathBuf::from);
        let agent_socket = runtime_directory
            .as_ref()
            .map(|directory| directory.join(AGENT_SOCKET));
        let mut local_sockets = Vec::new();
        if self.card_socket.exists() {
            local_sockets.push((
                CARD_SOCKET_VARIABLE,
                START_CARD_SOCKET,
                self.card_socket.clone(),
            ));
        }
        if let Some(socket) = agent_socket
            && socket_presence(&socket)?
        {
            local_sockets.push((AGENT_SOCKET_VARIABLE, START_AGENT_SOCKET, socket));
        }
        let preparation = format!(
            "install --directory --mode 0700 {forwarding_directory} && \
             rm --force {forwarding_directory}/{START_CARD_SOCKET} \
             {forwarding_directory}/{START_AGENT_SOCKET}"
        );
        self.try_run(address, HostKind::Source, &preparation, Stdio::null())?;
        for (variable, name, local) in &local_sockets {
            let remote = format!("{forwarding_directory}/{name}");
            session
                .args(["-o", "ExitOnForwardFailure=yes", "-R"])
                .arg(format!("{remote}:{}", local.display()));
            card_sockets.push((*variable, remote));
        }
        let start_text = start_command(start_program.trim(), &card_sockets);
        let elevated_command = self.source_command(&start_text);
        let outcome = output_relay::run(session.arg(&elevated_command).stdin(Stdio::null()))
            .map_err(|source| command_error("ssh", &source))?;
        if !outcome.status.success() {
            return Err(command_error(
                "ssh",
                &outcome.description(&elevated_command),
            ));
        }
        writeln!(
            std::io::stderr(),
            "cymenixos: deployment: system in memory starts at the restart"
        )
        .ok();
        Ok(())
    }

    fn try_await_image(&self, address: &RemoteAddress) -> Result<(), Self::Error> {
        let source_keys_file = self.source_keys_file(address);
        let source_keys = fs::read_to_string(&source_keys_file)
            .map_err(|error| command_error(&source_keys_file.display().to_string(), &error))?;
        let departure_start = Instant::now();
        while self.host_keys(address).as_deref() == Some(source_keys.as_str()) {
            if departure_start.elapsed() > DEPARTURE_BOUND {
                return Err(command_error(
                    "start",
                    &"the running system never stopped, so the system in memory did not start",
                ));
            }
            thread::sleep(ATTEMPT_PAUSE);
        }
        report("running system stopped", departure_start);
        let arrival_start = Instant::now();
        while let Err(report) = self.try_reach_image(address) {
            if arrival_start.elapsed() > ARRIVAL_BOUND {
                return Err(command_error(
                    "ssh",
                    &format!("the system in memory never answered with its seeded key: {report}"),
                ));
            }
            thread::sleep(ATTEMPT_PAUSE);
        }
        self.try_check_started_generation(address)?;
        report("system in memory answers", arrival_start);
        Ok(())
    }

    fn try_reach_image_cards(&self, address: &RemoteAddress) -> Result<CardRoute, Self::Error> {
        let runtime_directory = env::var_os(RUNTIME_VARIABLE)
            .map(PathBuf::from)
            .ok_or_else(|| command_error(RUNTIME_VARIABLE, &"no runtime directory"))?;
        let local_socket = image_card_socket(&runtime_directory, &address.host);
        try_prepare_local_socket(&local_socket)?;
        self.try_create_control_directory()?;
        self.try_run(address, HostKind::Image, "true", Stdio::null())?;
        self.try_forward_image_socket(address, "-L", &image_card_forwarding(&local_socket))?;
        let local_agent = runtime_directory.join(AGENT_SOCKET);
        let agent_access = if socket_presence(&local_agent)? {
            let preparation = format!(
                "install --directory --mode 0700 {DEPLOYMENT_DIRECTORY} && \
                 rm --force {IMAGE_AGENT_SOCKET}"
            );
            self.try_run(address, HostKind::Image, &preparation, Stdio::null())?;
            self.try_forward_image_socket(address, "-R", &image_agent_forwarding(&local_agent))?;
            CardAccess::Forwarded
        } else {
            CardAccess::Absent
        };
        writeln!(
            io::stderr(),
            "cymenixos: deployment: cards of {} reachable",
            address.host
        )
        .ok();
        Ok(self.image_card_route(address, agent_access))
    }

    fn try_send_preparation(
        &self,
        address: &RemoteAddress,
        preparation: &DeploymentPreparation,
    ) -> Result<(), Self::Error> {
        self.try_create_control_directory()?;
        let start = Instant::now();
        let paths = self.try_absent_paths(address, &try_preparation_paths(preparation)?)?;
        if paths.is_empty() {
            report("preparation present", start);
            return Ok(());
        }
        let relative_paths = paths.iter().map(|path| path.trim_start_matches('/'));
        let mut archive = Command::new("tar")
            .arg("--create")
            .arg("--directory")
            .arg("/")
            .args(relative_paths)
            .stdout(Stdio::piped())
            .spawn()
            .map_err(|error| command_error("tar", &error))?;
        let archive_output = archive
            .stdout
            .take()
            .ok_or_else(|| command_error("tar", &"no output"))?;
        self.try_run(
            address,
            HostKind::Image,
            PREPARATION_EXTRACTION,
            Stdio::from(archive_output),
        )?;
        let archive_status = archive
            .wait()
            .map_err(|error| command_error("tar", &error))?;
        if !archive_status.success() {
            return Err(command_error("tar", &archive_status));
        }
        report("preparation sent", start);
        Ok(())
    }

    fn try_send_copy(
        &self,
        address: &RemoteAddress,
        directory: &str,
    ) -> Result<String, Self::Error> {
        let directory_path = Path::new(directory);
        let (Some(parent), Some(name)) = (directory_path.parent(), directory_path.file_name())
        else {
            return Err(command_error(
                "tar",
                &format!("{directory} names no directory"),
            ));
        };
        let copy_directory = format!("{DEPLOYMENT_DIRECTORY}/copies");
        let remote_command =
            format!("mkdir -p {copy_directory} && tar -x -C {copy_directory} --numeric-owner");
        let mut archive = Command::new("tar")
            .args(["-c", "--numeric-owner"])
            .arg("-C")
            .arg(parent)
            .arg(name)
            .stdout(Stdio::piped())
            .spawn()
            .map_err(|error| command_error("tar", &error))?;
        let archive_output = archive
            .stdout
            .take()
            .ok_or_else(|| command_error("tar", &"standard output absent"))?;
        self.try_run(
            address,
            HostKind::Image,
            &remote_command,
            Stdio::from(archive_output),
        )?;
        let status = archive
            .wait()
            .map_err(|error| command_error("tar", &error))?;
        if !status.success() {
            return Err(command_error("tar", &status));
        }
        Ok(format!("{copy_directory}/{}", name.to_string_lossy()))
    }

    fn try_install(
        &self,
        address: &RemoteAddress,
        installation: &RemoteInstallation,
    ) -> Result<(), Self::Error> {
        self.try_create_control_directory()?;
        self.try_send_installation_files(address, installation)?;
        let start = Instant::now();
        let card_socket = &self.card_socket;
        let card_access = if card_socket.exists() {
            let removal = format!("rm --force {CARD_SOCKET}");
            self.try_run(address, HostKind::Image, &removal, Stdio::null())?;
            CardAccess::Forwarded
        } else {
            CardAccess::Absent
        };
        let runtime_directory = env::var_os(RUNTIME_VARIABLE).map(PathBuf::from);
        let forwardings: Vec<SocketForwarding> = match &runtime_directory {
            Some(directory) => try_find_card_forwardings(directory)?
                .into_iter()
                .filter(|forwarding| !forwarding.machine_presence(&address.host))
                .collect(),
            None => Vec::new(),
        };
        let agent_access = if forwardings.is_empty() {
            CardAccess::Absent
        } else {
            self.try_create_forwarding_directories(address, &forwardings)?;
            CardAccess::Forwarded
        };
        let pin_access = match &runtime_directory {
            Some(directory) if socket_presence(&directory.join(AGENT_SOCKET))? => {
                CardAccess::Forwarded
            }
            Some(_) | None => CardAccess::Absent,
        };
        let remote_command =
            installation_command(installation, card_access, agent_access, pin_access);
        let agent_forwarding = match (&runtime_directory, pin_access) {
            (Some(directory), CardAccess::Forwarded) => {
                let removal = format!("rm --force {IMAGE_AGENT_SOCKET}");
                self.try_run(address, HostKind::Image, &removal, Stdio::null())?;
                Some(image_agent_forwarding(&directory.join(AGENT_SOCKET)))
            }
            (Some(_) | None, _) => None,
        };
        let closure_removal = format!("rm --force {CLOSURE_SOCKET}");
        self.try_run(address, HostKind::Image, &closure_removal, Stdio::null())?;
        let serving = ClosureServing {
            socket: self.closure_socket_file(address),
            closure: installation.closure.clone(),
        };
        let closure_server = ClosureServer::try_from(serving)?;
        let closure_forwarding = format!("{CLOSURE_SOCKET}:{}", closure_server.socket().display());
        let mut session = self.standalone_session(address, HostKind::Image);
        session
            .args(["-o", "ExitOnForwardFailure=yes", "-R"])
            .arg(&closure_forwarding);
        if let Some(forwarding) = &agent_forwarding {
            session.args(["-R", forwarding]);
        }
        if let Some(directory) = &runtime_directory {
            for forwarding in &forwardings {
                let argument = forwarding.argument(directory);
                session
                    .args(["-o", "ExitOnForwardFailure=yes", "-R"])
                    .arg(argument);
            }
        }
        match card_access {
            CardAccess::Forwarded => {
                let forwarding = format!("{CARD_SOCKET}:{}", card_socket.display());
                session
                    .args(["-o", "ExitOnForwardFailure=yes", "-R"])
                    .arg(&forwarding);
            }
            CardAccess::Absent => {}
        }
        let relay_result = output_relay::run(session.arg(&remote_command).stdin(Stdio::null()))
            .map_err(|source| command_error("ssh", &source));
        let serving_result = closure_server.try_finish();
        let outcome = relay_result?;
        if !outcome.status.success() {
            return Err(command_error("ssh", &outcome.description(&remote_command)));
        }
        serving_result?;
        report("installed", start);
        Ok(())
    }

    fn try_read_challenge(&self, address: &RemoteAddress) -> Result<String, Self::Error> {
        self.try_create_control_directory()?;
        let remote_command = format!("cat {CHALLENGE_FILE}");
        let output = self
            .session(address, HostKind::Endpoint)
            .arg(&remote_command)
            .stdin(Stdio::null())
            .stderr(Stdio::inherit())
            .output()
            .map_err(|error| command_error("ssh", &error))?;
        if !output.status.success() {
            return Err(command_error(
                "ssh",
                &format!("{remote_command}: {}", output.status),
            ));
        }
        Ok(String::from_utf8_lossy(&output.stdout).into_owned())
    }

    fn try_read_firmware_digest(
        &self,
        address: &RemoteAddress,
        image: &str,
    ) -> Result<String, Self::Error> {
        self.try_create_control_directory()?;
        let remote_command = format!("sha256sum < {}", quoted_word(image));
        let output = self
            .session(address, HostKind::Source)
            .arg(&remote_command)
            .stdin(Stdio::null())
            .stderr(Stdio::inherit())
            .output()
            .map_err(|error| command_error("ssh", &error))?;
        if !output.status.success() {
            return Err(command_error(
                "ssh",
                &format!("{remote_command}: {}", output.status),
            ));
        }
        let text = String::from_utf8_lossy(&output.stdout);
        let digest = text.split_whitespace().next().unwrap_or_default();
        if digest.len() != 64
            || !digest
                .chars()
                .all(|character| character.is_ascii_hexdigit())
        {
            return Err(command_error(
                "ssh",
                &format!("{remote_command}: no digest of SHA-256"),
            ));
        }
        Ok(digest.to_owned())
    }

    fn try_await_endpoint(&self, address: &RemoteAddress) -> Result<String, Self::Error> {
        self.try_create_control_directory()?;
        let start = Instant::now();
        writeln!(
            std::io::stderr(),
            "cymenixos: deployment: waits for the endpoint of the unlocking after the restart"
        )
        .ok();
        let remote_command = format!("cat {CHALLENGE_FILE}");
        let mut last_complaint = String::new();
        while start.elapsed() < ENDPOINT_BOUND {
            let output = self
                .session(address, HostKind::Endpoint)
                .arg(&remote_command)
                .stdin(Stdio::null())
                .output()
                .map_err(|error| command_error("ssh", &error))?;
            let challenge = String::from_utf8_lossy(&output.stdout).into_owned();
            if output.status.success() && !challenge.trim().is_empty() {
                report("endpoint answers", start);
                return Ok(challenge);
            }
            let complaint = String::from_utf8_lossy(&output.stderr).into_owned();
            let complaint_end = complaint.trim().lines().last().unwrap_or_default();
            let former_end = last_complaint.trim().lines().last().unwrap_or_default();
            if complaint_end != former_end && !complaint_end.is_empty() {
                writeln!(
                    std::io::stderr(),
                    "cymenixos: deployment: the endpoint does not answer yet: {complaint_end}"
                )
                .ok();
            }
            last_complaint = complaint;
            thread::sleep(ATTEMPT_PAUSE);
        }
        Err(command_error(
            "ssh",
            &format!("no endpoint answered: {}", last_complaint.trim()),
        ))
    }

    fn try_open_shell(&self, address: &RemoteAddress) -> Result<(), Self::Error> {
        self.try_create_control_directory()?;
        self.source_host.set(SourceHost::RunningSystem);
        let start = Instant::now();
        writeln!(
            std::io::stderr(),
            "cymenixos: deployment: waits for the system of {} to admit {}",
            address.host,
            self.source_account
        )
        .ok();
        loop {
            let output = self
                .session(address, HostKind::Source)
                .arg("true")
                .stdin(Stdio::null())
                .output()
                .map_err(|error| command_error("ssh", &error))?;
            if output.status.success() {
                break;
            }
            if start.elapsed() >= SYSTEM_BOUND {
                let last_complaint = String::from_utf8_lossy(&output.stderr);
                return Err(command_error(
                    "ssh",
                    &format!("the system admits nobody: {}", last_complaint.trim()),
                ));
            }
            thread::sleep(ATTEMPT_PAUSE);
        }
        report("system answers", start);
        self.session(address, HostKind::Source)
            .arg("-t")
            .status()
            .map_err(|error| command_error("ssh", &error))?;
        Ok(())
    }

    fn try_send_unlock_line(&self, address: &RemoteAddress, line: &str) -> Result<(), Self::Error> {
        self.try_create_control_directory()?;
        let mut child = output_relay::spawn(
            self.session(address, HostKind::Endpoint)
                .arg(UNLOCK_PROGRAM)
                .stdin(Stdio::piped()),
        )
        .map_err(|error| command_error("ssh", &error))?;
        if let Some(mut input) = child.stdin.take() {
            writeln!(input, "{line}").map_err(|error| command_error("ssh", &error))?;
        }
        let outcome = output_relay::wait(child).map_err(|error| command_error("ssh", &error))?;
        if !outcome.status.success() {
            return Err(command_error("ssh", &outcome.description(UNLOCK_PROGRAM)));
        }
        Ok(())
    }

    fn try_admit_keys(&self, address: &RemoteAddress, keys: &str) -> Result<(), Self::Error> {
        self.try_create_control_directory()?;
        let remote_command = self.source_command(ADMISSION_COMMAND);
        let mut child = output_relay::spawn(
            self.session(address, HostKind::Source)
                .arg(&remote_command)
                .stdin(Stdio::piped()),
        )
        .map_err(|error| command_error("ssh", &error))?;
        if let Some(mut input) = child.stdin.take() {
            writeln!(input, "{keys}").map_err(|error| command_error("ssh", &error))?;
        }
        let outcome = output_relay::wait(child).map_err(|error| command_error("ssh", &error))?;
        if !outcome.status.success() {
            return Err(command_error("ssh", &outcome.description(&remote_command)));
        }
        Ok(())
    }

    fn try_send_generation(
        &self,
        address: &RemoteAddress,
        generation: &str,
    ) -> Result<(), Self::Error> {
        let start = Instant::now();
        self.try_create_control_directory()?;
        let options = self.session_options(address, HostKind::Machine).join(" ");
        let destination = self.session_destination(address, HostKind::Machine);
        let store = format!("ssh-ng://{destination}");
        let outcome = output_relay::run(
            Command::new("nix")
                .args(generation_copy_arguments(&store, generation))
                .env("NIX_SSHOPTS", options)
                .stdin(Stdio::null()),
        )
        .map_err(|error| command_error("nix", &error))?;
        if !outcome.status.success() {
            let invocation = format!("nix copy --to {store} {generation}");
            return Err(command_error("nix", &outcome.description(&invocation)));
        }
        step_report("switch", "generation sent", start);
        Ok(())
    }

    fn try_switch(&self, address: &RemoteAddress, generation: &str) -> Result<(), Self::Error> {
        let start = Instant::now();
        self.try_create_control_directory()?;
        let Some(runtime_variable) = env::var_os(RUNTIME_VARIABLE) else {
            return Err(command_error(
                RUNTIME_VARIABLE,
                &"names no directory of the agent and the cards",
            ));
        };
        let local_runtime = PathBuf::from(runtime_variable);
        let machine_name = try_read_machine_name()?;
        let forwardings =
            try_find_switch_forwardings(&local_runtime, &machine_name, &address.host)?;
        let remote_runtime = self.try_prepare_forwarding_directories(address, &forwardings)?;
        let mut forwarding_arguments = Vec::new();
        for forwarding in &forwardings {
            forwarding_arguments.push("-R".to_owned());
            forwarding_arguments.push(forwarding.argument(&remote_runtime, &local_runtime));
        }
        let mut session = self.switch_session(address, &forwarding_arguments, generation);
        let outcome =
            output_relay::run(&mut session).map_err(|error| command_error("ssh", &error))?;
        if !outcome.status.success() {
            let remote_command = switch_command(generation);
            return Err(command_error("ssh", &outcome.description(&remote_command)));
        }
        step_report("switch", "host switched", start);
        Ok(())
    }

    fn try_restart(&self, address: &RemoteAddress) -> Result<(), Self::Error> {
        let remote_command = "nohup sh -c 'sleep 1; reboot' < /dev/null > /dev/console 2>&1 &";
        self.try_run(address, HostKind::Image, remote_command, Stdio::null())?;
        try_release_image_cards(&address.host)
    }

    fn try_power_off(&self, address: &RemoteAddress) -> Result<(), Self::Error> {
        let remote_command = "nohup sh -c 'sleep 1; poweroff' < /dev/null > /dev/console 2>&1 &";
        self.try_run(address, HostKind::Image, remote_command, Stdio::null())?;
        try_release_image_cards(&address.host)?;
        let departure_start = Instant::now();
        while self.host_keys(address).is_some() {
            if departure_start.elapsed() > DEPARTURE_BOUND {
                return Err(command_error(
                    "power off",
                    &"the system in memory never stopped answering",
                ));
            }
            thread::sleep(ATTEMPT_PAUSE);
        }
        report("system in memory stopped", departure_start);
        thread::sleep(POWER_OFF_PAUSE);
        report("machine powered off", departure_start);
        Ok(())
    }
}

fn public_key_file(private_file: &Path) -> PathBuf {
    let mut public_text = private_file.as_os_str().to_owned();
    public_text.push(".pub");
    PathBuf::from(public_text)
}

#[cfg(test)]
mod tests {
    use transition_application::window_heading::WindowHeading;

    #[test]
    fn a_switch_sends_a_generation_built_here_that_no_key_signed() {
        let arguments =
            generation_copy_arguments("ssh-ng://clemens@oro", "/nix/store/a-generation");

        assert!(arguments.contains(&"--no-check-sigs".to_owned()));
        assert_eq!(
            arguments.last().map(String::as_str),
            Some("/nix/store/a-generation")
        );
    }

    #[test]
    fn an_installation_opens_its_own_connection_so_no_older_master_keeps_its_forwardings() {
        let options = [
            "-o",
            "ServerAliveCountMax=6",
            "-o",
            "ControlMaster=auto",
            "-o",
            "ControlPersist=300",
            "-o",
            "ControlPath=/run/image-%C",
            "-p",
            "22",
        ]
        .map(str::to_owned)
        .to_vec();

        let standalone = standalone_options(options);

        let expectation = [
            "-o",
            "ServerAliveCountMax=6",
            "-p",
            "22",
            "-o",
            "ControlMaster=no",
        ];
        assert_eq!(standalone, expectation);
    }

    #[test]
    fn an_older_image_leaves_a_store_an_aborted_installation_joined_before_the_import() {
        let older = import_text(SourceHost::OlderImage);
        let running = import_text(SourceHost::RunningSystem);

        assert!(older.starts_with("{ [ -w /nix/store ] || umount --lazy /nix/store; }"));
        assert_eq!(running, "nix-store --import > /dev/null");
    }

    #[test]
    fn the_public_key_of_a_host_with_dots_is_named_after_its_private_key() {
        let private_file = Path::new("/run/keys/192.168.178.43-22-image-host-key");

        let public_file = public_key_file(private_file);

        let expectation = PathBuf::from("/run/keys/192.168.178.43-22-image-host-key.pub");
        assert_eq!(public_file, expectation);
    }

    use super::*;

    fn image_address() -> RemoteAddress {
        RemoteAddress {
            host: "oro".to_owned(),
            port: 22,
        }
    }

    #[test]
    fn the_cards_of_the_system_in_memory_arrive_where_the_race_finds_a_forwarded_card() {
        let local_socket = image_card_socket(Path::new("/run/user/1000"), "oro");

        assert_eq!(
            image_card_forwarding(&local_socket),
            "/run/user/1000/p11-kit-remote/oro/pkcs11:/run/user/0/p11-kit/pkcs11"
        );
    }

    #[test]
    fn the_agent_of_the_account_answers_for_the_cards_of_the_system_in_memory() {
        let runtime_directory = Path::new("/run/user/1000");

        assert_eq!(
            image_agent_forwarding(&runtime_directory.join(AGENT_SOCKET)),
            "/run/cymenixos/deployment/card-agent.socket:/run/user/1000/gnupg/S.gpg-agent"
        );
    }

    #[test]
    fn a_request_over_the_route_asks_the_forwarded_agent_of_the_account_for_a_pin() {
        let host = RemoteHost::from(());

        let route = host.image_card_route(&image_address(), CardAccess::Forwarded);

        assert_eq!(
            route.arguments.iter().rev().take(4).collect::<Vec<_>>(),
            vec![
                "CARD_AGENT_SOCKET=/run/cymenixos/deployment/card-agent.socket",
                "env",
                "root@oro",
                "--"
            ]
        );
    }

    #[test]
    fn the_route_to_the_cards_of_the_system_in_memory_is_the_session_of_the_deployment() {
        let host = RemoteHost::from(());

        let route = host.image_card_route(&image_address(), CardAccess::Absent);

        let control_path = host.known_hosts_directory.join("image-%C");
        let known_hosts = host.known_hosts_directory.join("oro-22");
        assert_eq!(route.name, "oro");
        assert_eq!(route.program, "ssh");
        assert!(
            route
                .arguments
                .contains(&format!("ControlPath={}", control_path.display()))
        );
        assert!(
            route
                .arguments
                .contains(&format!("UserKnownHostsFile={}", known_hosts.display()))
        );
        assert_eq!(
            route.arguments.iter().rev().take(2).collect::<Vec<_>>(),
            vec!["root@oro", "--"]
        );
    }

    #[test]
    fn an_installation_names_its_disks_the_keys_and_the_secrets_it_sent() {
        let installation = RemoteInstallation {
            window_heading: WindowHeading::default(),
            generation: "/nix/store/a-generation".to_owned(),
            closure: "/nix/store/a-closure".to_owned(),
            overwrites: vec!["disk-a".to_owned(), "disk-b".to_owned()],
            key_file: None,
            passphrase: Some(InstallationPassphrase::File {
                path: "/home/owner/passphrase".to_owned(),
            }),
            copies: Vec::new(),
            secrets: vec![SecretPlacement {
                source: "/home/owner/keys.txt".to_owned(),
                target: "/persist/age/keys.txt".to_owned(),
            }],
        };

        let command = installation_command(
            &installation,
            CardAccess::Absent,
            CardAccess::Absent,
            CardAccess::Absent,
        );

        let expectation = "cymenixos install '/nix/store/a-generation' \
                           --closure '/nix/store/a-closure' \
                           --closure-socket /run/cymenixos/deployment/closure.socket \
                           --overwrite 'disk-a' --overwrite 'disk-b' \
                           --passphrase-file /run/cymenixos/deployment/passphrase \
                           --secret '/run/cymenixos/deployment/secret-0:/persist/age/keys.txt'";
        assert_eq!(command, expectation);
    }

    #[test]
    fn an_installation_with_a_card_of_the_client_finds_its_forwarded_socket() {
        let installation = RemoteInstallation {
            window_heading: WindowHeading {
                text: "Deployment of oro, step {step} of 7".to_owned(),
                step: 4,
            },
            generation: "/nix/store/a-generation".to_owned(),
            closure: "/nix/store/a-closure".to_owned(),
            overwrites: Vec::new(),
            key_file: None,
            passphrase: None,
            secrets: Vec::new(),
            copies: Vec::new(),
        };

        let command = installation_command(
            &installation,
            CardAccess::Forwarded,
            CardAccess::Forwarded,
            CardAccess::Forwarded,
        );

        let expectation = "PCSCLITE_CSOCK_NAME=/run/cymenixos/deployment/card.socket \
                           CARD_AGENT_SOCKET=/run/cymenixos/deployment/card-agent.socket \
                           XDG_RUNTIME_DIR=/run/user/0 \
                           CYMENIXOS_WINDOW_HEADING='Deployment of oro, step {step} of 7' \
                           CYMENIXOS_WINDOW_STEP=4 \
                           cymenixos install '/nix/store/a-generation' \
                           --closure '/nix/store/a-closure' \
                           --closure-socket /run/cymenixos/deployment/closure.socket";
        assert_eq!(command, expectation);
    }

    #[test]
    fn an_account_beside_root_reaches_the_running_system_through_sudo() {
        let remote_host = RemoteHost::from(RemoteHostParts {
            source_account: "clemens".to_owned(),
        });

        let command = remote_host.source_command("tar -x -C '/run'");

        assert_eq!(command, "sudo -n sh -c 'tar -x -C '\\''/run'\\'''");
    }

    #[test]
    fn root_reaches_the_running_system_directly() {
        let remote_host = RemoteHost::default();

        let command = remote_host.source_command("tar -x -C /run");

        assert_eq!(command, "tar -x -C /run");
    }

    #[test]
    fn the_start_program_receives_the_forwarded_card_and_agent_and_the_deployment() {
        let card_sockets = [
            (
                "PCSCLITE_CSOCK_NAME",
                "/tmp/cymenixos-deployment-22/card.socket".to_owned(),
            ),
            (
                "CARD_AGENT_SOCKET",
                "/tmp/cymenixos-deployment-22/agent.socket".to_owned(),
            ),
        ];

        let command = start_command("/nix/store/a-memory-start/bin/memory-start", &card_sockets);

        assert_eq!(
            command,
            "PCSCLITE_CSOCK_NAME='/tmp/cymenixos-deployment-22/card.socket' \
             CARD_AGENT_SOCKET='/tmp/cymenixos-deployment-22/agent.socket' \
             '/nix/store/a-memory-start/bin/memory-start' /run/cymenixos/deployment"
        );
    }

    #[test]
    fn a_word_with_a_quote_stays_one_word() {
        assert_eq!(quoted_word("it's"), "'it'\\''s'");
    }

    #[test]
    fn a_flavor_of_the_generation_of_the_image_is_that_image() {
        let presence = image_presence(
            "/nix/store/a-generation/flavors/console\n",
            "/nix/store/a-generation\n",
        );

        assert_eq!(presence, ImagePresence::Presence);
    }

    #[test]
    fn another_generation_is_an_older_image() {
        let presence = image_presence(
            "/nix/store/b-generation/flavors/console",
            "/nix/store/a-generation",
        );

        assert_eq!(presence, ImagePresence::Staleness);
    }

    fn remote_host_factory() -> RemoteHost {
        RemoteHost {
            known_hosts_directory: PathBuf::from("/tmp/deployment"),
            card_socket: PathBuf::from("/run/pcscd/pcscd.comm"),
            source_account: ROOT_ACCOUNT.to_owned(),
            source_host: Cell::new(SourceHost::RunningSystem),
            resolved_addresses: RefCell::new(BTreeMap::new()),
            answering_addresses: RefCell::new(BTreeMap::new()),
            image_names: RefCell::new(BTreeMap::new()),
            configuration_reach: ConfigurationReach::Absence,
            host_settings: RefCell::new(BTreeMap::new()),
        }
    }

    fn session_words(command: &Command) -> Vec<String> {
        command
            .get_args()
            .map(|word| word.to_string_lossy().into_owned())
            .collect()
    }

    #[test]
    fn the_endpoint_whose_name_no_longer_resolves_is_reached_where_its_machine_answered() {
        let remote_host = remote_host_factory();
        let address = RemoteAddress {
            host: "rehearsal.invalid".to_owned(),
            port: 22,
        };
        let answering = IpAddr::from([10, 0, 2, 100]);
        remote_host
            .answering_addresses
            .borrow_mut()
            .insert(address.clone(), answering);

        let words = session_words(&remote_host.session(&address, HostKind::Endpoint));

        assert!(
            words
                .windows(2)
                .any(|pair| pair == ["-o", "HostName=10.0.2.100"])
        );
        assert!(
            words
                .windows(2)
                .any(|pair| pair == ["-o", "HostKeyAlias=rehearsal.invalid"])
        );
    }

    #[test]
    fn a_session_reads_no_configuration_file_and_keeps_only_where_its_host_is() {
        let mut remote_host = remote_host_factory();
        remote_host.configuration_reach = ConfigurationReach::Account;
        let address = switch_address();
        let configuration = "hostname 192.168.178.250\nhostkeyalias oro\n\
                             remoteforward /run/user/1000/gnupg-remote/amaru/S.gpg-agent \
                             /run/user/1000/gnupg/S.gpg-agent\n";
        remote_host.host_settings.borrow_mut().insert(
            address.host.clone(),
            host_settings(configuration, &|_| true),
        );

        let words = session_words(&remote_host.session(&address, HostKind::Machine));

        assert!(words.windows(2).any(|pair| pair == ["-F", "none"]));
        assert!(
            words
                .windows(2)
                .any(|pair| pair == ["-o", "hostname=192.168.178.250"])
        );
        assert!(!words.iter().any(|word| word.contains("remoteforward")));
    }

    fn switch_address() -> RemoteAddress {
        RemoteAddress {
            host: "oro".to_owned(),
            port: 22,
        }
    }

    #[test]
    fn a_switch_forwards_only_the_sockets_that_answer_now_and_never_a_dead_leftover() {
        let candidates = vec![
            PathBuf::from("gnupg/S.gpg-agent"),
            PathBuf::from("p11-kit/pkcs11"),
            PathBuf::from("p11-kit-remote/192.168.178.43/pkcs11"),
            PathBuf::from("p11-kit-remote/nani/pkcs11"),
        ];
        let answering = |local: &Path| -> Result<bool, Error> {
            Ok(local == Path::new("gnupg/S.gpg-agent") || local == Path::new("p11-kit/pkcs11"))
        };

        let forwardings = try_select_answering_forwardings(&candidates, "amaru", &answering);

        let arguments: Option<Vec<String>> = forwardings.ok().map(|forwardings| {
            forwardings
                .iter()
                .map(|forwarding| {
                    forwarding.argument(Path::new("/run/user/1000"), Path::new("/run/user/1000"))
                })
                .collect()
        });
        assert_eq!(
            arguments,
            Some(vec![
                "/run/user/1000/gnupg-remote/amaru/S.gpg-agent:/run/user/1000/gnupg/S.gpg-agent"
                    .to_owned(),
                "/run/user/1000/p11-kit-remote/amaru/pkcs11:/run/user/1000/p11-kit/pkcs11"
                    .to_owned(),
            ])
        );
    }

    #[test]
    fn a_deployment_leaves_neither_the_card_socket_of_its_host_nor_its_directory_behind() {
        let runtime_directory = Path::new("/run/user/1000");

        let leftovers = image_card_leftovers(runtime_directory, "oro.local");

        assert_eq!(
            leftovers,
            vec![
                PathBuf::from("/run/user/1000/p11-kit-remote/oro.local/pkcs11"),
                PathBuf::from("/run/user/1000/p11-kit-remote/oro.local"),
            ]
        );
    }

    #[test]
    fn a_switch_checks_the_host_key_declared_under_the_name_of_the_host_alone() {
        let remote_host = remote_host_factory();

        let words = session_words(&remote_host.switch_session(
            &switch_address(),
            &[],
            "/nix/store/a-generation",
        ));

        for option in [
            "StrictHostKeyChecking=yes",
            "CheckHostIP=no",
            "HostKeyAlias=oro",
            "StreamLocalBindUnlink=yes",
            "ControlMaster=no",
            "ExitOnForwardFailure=yes",
        ] {
            assert!(words.iter().any(|word| word == option), "{option}");
        }
        assert!(
            !words
                .iter()
                .any(|word| word.starts_with("UserKnownHostsFile="))
        );
    }

    #[test]
    fn a_switch_forwards_the_cards_before_the_host_and_asks_for_no_terminal() {
        let remote_host = RemoteHost {
            source_account: "clemens".to_owned(),
            ..remote_host_factory()
        };
        let forwarding =
            "/run/user/1000/gnupg-remote/amaru/S.gpg-agent:/run/user/1000/gnupg/S.gpg-agent";
        let arguments = vec!["-R".to_owned(), forwarding.to_owned()];

        let words = session_words(&remote_host.switch_session(
            &switch_address(),
            &arguments,
            "/nix/store/a-generation",
        ));

        let forwarding_position = words.iter().position(|word| word == forwarding);
        let host_position = words.iter().position(|word| word == "clemens@oro");
        assert!(forwarding_position < host_position);
        assert!(!words.iter().any(|word| word == "-t" || word == "-tt"));
        assert_eq!(
            words.last().map(String::as_str),
            Some("sudo -n sh -c 'cymenixos switch '\\''/nix/store/a-generation'\\'''")
        );
    }

    #[test]
    fn a_switch_creates_the_directory_of_every_forwarded_socket_below_the_runtime_of_the_account() {
        let forwardings = vec![SwitchForwarding::from(SwitchForwardingParts {
            local: Path::new("gnupg/S.gpg-agent"),
            machine_name: "amaru",
        })];

        let command = forwarding_directory_command(&forwardings);

        assert_eq!(
            command,
            "set -e; runtime_directory=\"/run/user/$(id -u)\"; \
             mkdir -p -m 0700 \"$runtime_directory/gnupg-remote/amaru\"; \
             printf '%s\\n' \"$runtime_directory\""
        );
    }

    #[test]
    fn a_known_host_of_the_system_in_memory_names_its_announced_name_and_its_port() {
        let lines = [
            known_host_line("oro.local", 22, "ssh-ed25519 AAAA\n"),
            known_host_line("oro.local", 2222, "ssh-ed25519 AAAA"),
        ];

        assert_eq!(
            lines,
            [
                "oro.local ssh-ed25519 AAAA\n".to_owned(),
                "[oro.local]:2222 ssh-ed25519 AAAA\n".to_owned(),
            ]
        );
    }

    #[test]
    fn the_system_in_memory_is_reached_at_its_announced_name_with_its_seeded_key_alone() {
        let remote_host = remote_host_factory();
        let address = RemoteAddress {
            host: "192.0.2.1".to_owned(),
            port: 22,
        };
        remote_host
            .image_names
            .borrow_mut()
            .insert(address.clone(), "oro.local".to_owned());

        let words = session_words(&remote_host.session(&address, HostKind::Image));

        let checking = words.iter().any(|word| word == "StrictHostKeyChecking=yes");
        assert_eq!(
            (checking, words.last().map(String::as_str)),
            (true, Some("root@oro.local"))
        );
    }

    #[test]
    fn a_system_in_memory_without_an_announced_name_is_reached_at_its_address() {
        let remote_host = remote_host_factory();
        let address = RemoteAddress {
            host: "192.0.2.1".to_owned(),
            port: 22,
        };

        let words = session_words(&remote_host.session(&address, HostKind::Image));

        let checking = words
            .iter()
            .any(|word| word == "StrictHostKeyChecking=accept-new");
        assert_eq!(
            (checking, words.last().map(String::as_str)),
            (true, Some("root@192.0.2.1"))
        );
    }

    #[test]
    fn the_system_in_memory_has_a_file_of_known_hosts_of_its_own() {
        let remote_host = remote_host_factory();
        let address = RemoteAddress {
            host: "192.0.2.1".to_owned(),
            port: 2222,
        };

        let file = remote_host.known_hosts_file(&address);

        assert_eq!(file, PathBuf::from("/tmp/deployment/192.0.2.1-2222"));
    }
}
