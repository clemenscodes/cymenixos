mod error;
mod seed_archive;
mod socket_forwarding;

use core::cell::Cell;
use std::env;
use std::fs;
use std::fs::File;
use std::io;
use std::io::Write;
use std::os::unix::fs::FileTypeExt as _;
use std::os::unix::fs::PermissionsExt as _;
use std::path::Path;
use std::path::PathBuf;
use std::process::Command;
use std::process::Stdio;
use std::thread;
use std::time::Duration;
use std::time::Instant;

use transition_application::port::remote_host;
use transition_application::port::remote_host::ImagePresence;
use transition_application::port::remote_host::InstallationPassphrase;
use transition_application::port::remote_host::RemoteAddress;
use transition_application::port::remote_host::RemoteInstallation;
use transition_application::port::remote_host::Sealing;
use transition_application::storage::secret_placement::SecretPlacement;

pub use error::Error;
use error::parts::ErrorParts;
use socket_forwarding::CARD_RUNTIME_DIRECTORY;
use socket_forwarding::SocketForwarding;

const ADMISSION_COMMAND: &str = "cymenixos accept";
const DEPLOYMENT_DIRECTORY: &str = "/run/cymenixos/deployment";
const DEPARTURE_BOUND: Duration = Duration::from_secs(120);
const POWER_OFF_PAUSE: Duration = Duration::from_secs(15);
const ARRIVAL_BOUND: Duration = Duration::from_secs(600);
const ENDPOINT_BOUND: Duration = Duration::from_mins(15);
const SYSTEM_BOUND: Duration = Duration::from_mins(5);
const PROGRESS_INTERVAL: Duration = Duration::from_secs(10);
const TENTH_GIGABYTE: u64 = 100_000_000;
const MEGABYTE: u64 = 1_000_000;
const ATTEMPT_PAUSE: Duration = Duration::from_secs(2);
const SCAN_ATTEMPTS: u32 = 3;
const CHALLENGE_FILE: &str = "/run/cymenixos/unlocking.challenge";
const UNLOCK_PROGRAM: &str = "/bin/unlock";
const SEALING_DIRECTORY: &str = "/etc/cymenixos/sealings";
const LOCAL_SEALING_DIRECTORY: &str = "cymenixos/sealings";
const PRIVATE_MODE: u32 = 0o700;
const CARD_SOCKET_VARIABLE: &str = "PCSCLITE_CSOCK_NAME";
const CARD_SOCKET_DEFAULT: &str = "/run/pcscd/pcscd.comm";
const CARD_SOCKET: &str = "/run/cymenixos/deployment/card.socket";
const ROOT_ACCOUNT: &str = "root";
const GENERATION_FILE: &str = "generation";
const START_FILE: &str = "start";
const START_CLOSURE_DIRECTORY: &str = "start-closure";
const START_CARD_SOCKET: &str = "card.socket";
const START_AGENT_SOCKET: &str = "agent.socket";
const AGENT_SOCKET_VARIABLE: &str = "CARD_AGENT_SOCKET";
const FIRMWARE_MEASUREMENTS: &str = "/sys/kernel/security/tpm0/binary_bios_measurements";
const GENERATION_LINK: &str = "/run/cymenixos/generation";
const RUNTIME_VARIABLE: &str = "XDG_RUNTIME_DIR";
const AGENT_SOCKET: &str = "gnupg/S.gpg-agent";
const FORWARDED_CARD_DIRECTORY: &str = "p11-kit-remote";
const FORWARDED_CARD_SOCKET: &str = "pkcs11";
const FORWARDED_AGENT_DIRECTORY: &str = "gnupg-remote";
const FORWARDED_AGENT_SOCKET: &str = "S.gpg-agent";

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
enum HostKind {
    Source,
    Image,
    Endpoint,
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

fn tenths_text(tenths: u64) -> String {
    format!("{}.{}", tenths / 10, tenths % 10)
}

fn progress_line(sent_bytes: u64, total_bytes: Option<u64>, start: Instant) -> String {
    let seconds = start.elapsed().as_secs().max(1);
    let rate = sent_bytes / seconds;
    let sent_text = tenths_text(sent_bytes / TENTH_GIGABYTE);
    let rate_text = rate / MEGABYTE;
    let Some(total_bytes) = total_bytes else {
        return format!("cymenixos: deployment: closure {sent_text} GB sent, {rate_text} MB/s");
    };
    let total_text = tenths_text(total_bytes / TENTH_GIGABYTE);
    let remaining_minutes = total_bytes.saturating_sub(sent_bytes) / rate.max(1) / 60 + 1;
    format!(
        "cymenixos: deployment: closure {sent_text} of {total_text} GB, {rate_text} MB/s, \
         about {remaining_minutes} minutes left"
    )
}

fn try_copy_with_progress(
    source: &mut impl io::Read,
    target: &mut impl Write,
    total_bytes: Option<u64>,
    start: Instant,
) -> Result<(), Error> {
    let mut buffer = vec![0_u8; 1 << 20];
    let mut sent_bytes: u64 = 0;
    let mut last_report = Instant::now();
    loop {
        let count = source
            .read(&mut buffer)
            .map_err(|error| command_error("tar", &error))?;
        if count == 0 {
            return Ok(());
        }
        target
            .write_all(buffer.get(..count).unwrap_or_default())
            .map_err(|error| command_error("ssh", &error))?;
        sent_bytes += count as u64;
        if last_report.elapsed() >= PROGRESS_INTERVAL {
            writeln!(
                std::io::stderr(),
                "{}",
                progress_line(sent_bytes, total_bytes, start)
            )
            .ok();
            last_report = Instant::now();
        }
    }
}

fn report(event: &str, start: Instant) {
    let seconds = start.elapsed().as_secs();
    writeln!(
        std::io::stderr(),
        "cymenixos: deployment: {event} ({seconds}s)"
    )
    .ok();
}

fn quoted_word(word: &str) -> String {
    format!("'{}'", word.replace('\'', "'\\''"))
}

fn installation_command(
    installation: &RemoteInstallation,
    card_access: CardAccess,
    agent_access: CardAccess,
) -> String {
    let mut words = match card_access {
        CardAccess::Forwarded => vec![format!("{CARD_SOCKET_VARIABLE}={CARD_SOCKET}")],
        CardAccess::Absent => Vec::new(),
    };
    match agent_access {
        CardAccess::Forwarded => {
            words.push(format!("{RUNTIME_VARIABLE}={CARD_RUNTIME_DIRECTORY}"));
        }
        CardAccess::Absent => {}
    }
    words.extend([
        "cymenixos".to_owned(),
        "install".to_owned(),
        quoted_word(&installation.generation),
        "--closure".to_owned(),
        quoted_word(&installation.closure),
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

fn start_command(start_program: &str, card_sockets: &[(&str, String)]) -> String {
    let mut words: Vec<String> = card_sockets
        .iter()
        .map(|(variable, path)| format!("{variable}={}", quoted_word(path)))
        .collect();
    words.push(quoted_word(start_program));
    words.push(DEPLOYMENT_DIRECTORY.to_owned());
    words.join(" ")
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
        let import_command = self.source_command("nix-store --import > /dev/null");
        let import_status = self
            .session(address, HostKind::Source)
            .arg(&import_command)
            .stdin(Stdio::from(export_output))
            .status()
            .map_err(|error| command_error("ssh", &error))?;
        let export_status = export
            .wait()
            .map_err(|error| command_error("nix-store", &error))?;
        if !export_status.success() {
            return Err(command_error("nix-store", &export_status));
        }
        if !import_status.success() {
            return Err(command_error(
                "ssh",
                &format!("{import_command}: {import_status}"),
            ));
        }
        report("start program sent", start);
        Ok(())
    }

    fn try_read_endpoint_output(
        &self,
        address: &RemoteAddress,
        remote_command: &str,
    ) -> Result<Vec<u8>, Error> {
        let output = self
            .session(address, HostKind::Endpoint)
            .arg(remote_command)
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
        Ok(output.stdout)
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

    fn session(&self, address: &RemoteAddress, kind: HostKind) -> Command {
        let mut command = Command::new("ssh");
        command
            .arg("-p")
            .arg(address.port.to_string())
            .args(["-o", "BatchMode=yes", "-o", "ConnectTimeout=5"])
            .args(["-o", "ServerAliveInterval=5", "-o", "ServerAliveCountMax=6"]);
        let control_name = match kind {
            HostKind::Source => "source-%C",
            HostKind::Image => "image-%C",
            HostKind::Endpoint => "endpoint-%C",
        };
        let control_path = self.known_hosts_directory.join(control_name);
        command
            .args(["-o", "ControlMaster=auto", "-o", "ControlPersist=300"])
            .arg("-o")
            .arg(format!("ControlPath={}", control_path.display()));
        if kind == HostKind::Source && self.source_host.get() == SourceHost::OlderImage {
            let probe_hosts = self.probe_hosts_file(address);
            command
                .arg("-o")
                .arg(format!("UserKnownHostsFile={}", probe_hosts.display()))
                .args(["-o", "GlobalKnownHostsFile=none"])
                .args(["-o", "StrictHostKeyChecking=yes"]);
        }
        if kind == HostKind::Image {
            let known_hosts = self.known_hosts_file(address);
            command
                .arg("-o")
                .arg(format!("UserKnownHostsFile={}", known_hosts.display()))
                .args(["-o", "GlobalKnownHostsFile=none"])
                .args(["-o", "StrictHostKeyChecking=accept-new"]);
        }
        let account = match kind {
            HostKind::Source => self.source_session_account(),
            HostKind::Image | HostKind::Endpoint => ROOT_ACCOUNT,
        };
        command.arg(format!("{account}@{}", address.host));
        command
    }

    fn source_session_account(&self) -> &str {
        match self.source_host.get() {
            SourceHost::RunningSystem => self.source_account.as_str(),
            SourceHost::OlderImage => ROOT_ACCOUNT,
        }
    }

    fn source_command(&self, remote_command: &str) -> String {
        if self.source_session_account() == ROOT_ACCOUNT {
            return remote_command.to_owned();
        }
        let quoted_command = quoted_word(remote_command);
        format!("sudo -n sh -c {quoted_command}")
    }

    fn try_run(
        &self,
        address: &RemoteAddress,
        kind: HostKind,
        remote_command: &str,
        input: Stdio,
    ) -> Result<(), Error> {
        self.try_create_control_directory()?;
        let status = self
            .session(address, kind)
            .arg(remote_command)
            .stdin(input)
            .status()
            .map_err(|source| command_error("ssh", &source))?;
        if status.success() {
            return Ok(());
        }
        Err(command_error("ssh", &format!("{remote_command}: {status}")))
    }

    fn probe_hosts_file(&self, address: &RemoteAddress) -> PathBuf {
        let name = format!("{}-{}-probe-hosts", address.host, address.port);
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
            .arg(format!("readlink {GENERATION_LINK}"))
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

    fn try_scan_keys(address: &RemoteAddress) -> Result<String, Error> {
        let output = Command::new("ssh-keyscan")
            .arg("-p")
            .arg(address.port.to_string())
            .args(["-T", "10", "-t", "ed25519"])
            .arg(&address.host)
            .stdin(Stdio::null())
            .output()
            .map_err(|error| command_error("ssh-keyscan", &error))?;
        let text = String::from_utf8_lossy(&output.stdout);
        let mut key_lines: Vec<&str> = text
            .lines()
            .filter(|line| !line.is_empty() && !line.starts_with('#'))
            .collect();
        key_lines.sort_unstable();
        if key_lines.is_empty() {
            let report = String::from_utf8_lossy(&output.stderr);
            return Err(command_error(
                "ssh-keyscan",
                &format!("no host key ({}): {}", output.status, report.trim()),
            ));
        }
        Ok(key_lines.join("\n"))
    }

    fn host_keys(address: &RemoteAddress) -> Option<String> {
        Self::try_scan_keys(address).ok()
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
        let mut child = self
            .session(address, HostKind::Image)
            .arg(&remote_command)
            .stdin(Stdio::piped())
            .spawn()
            .map_err(|error| command_error("ssh", &error))?;
        if let Some(mut input) = child.stdin.take() {
            input
                .write_all(text.as_bytes())
                .map_err(|error| command_error("ssh", &error))?;
        }
        let status = child.wait().map_err(|error| command_error("ssh", &error))?;
        if !status.success() {
            return Err(command_error("ssh", &format!("{remote_command}: {status}")));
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
            .arg(format!("{ROOT_ACCOUNT}@{}", address.host))
            .arg(format!("readlink {GENERATION_LINK}"))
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
        let mut child = self
            .session(address, HostKind::Source)
            .arg(&elevated_command)
            .stdin(Stdio::piped())
            .spawn()
            .map_err(|error| command_error("ssh", &error))?;
        if let Some(mut input) = child.stdin.take() {
            input
                .write_all(&archive)
                .map_err(|error| command_error("ssh", &error))?;
        }
        let status = child.wait().map_err(|error| command_error("ssh", &error))?;
        if !status.success() {
            return Err(command_error(
                "ssh",
                &format!("{elevated_command}: {status}"),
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
        let mut scan = Self::try_scan_keys(address);
        for _ in 1..SCAN_ATTEMPTS {
            if scan.is_ok() {
                break;
            }
            thread::sleep(ATTEMPT_PAUSE);
            scan = Self::try_scan_keys(address);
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
        let status = session
            .arg("-t")
            .arg(&elevated_command)
            .stdin(Stdio::inherit())
            .status()
            .map_err(|source| command_error("ssh", &source))?;
        if !status.success() {
            return Err(command_error(
                "ssh",
                &format!("{elevated_command}: {status}"),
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
        while Self::host_keys(address).as_deref() == Some(source_keys.as_str()) {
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
        while Self::host_keys(address).is_none() {
            if arrival_start.elapsed() > ARRIVAL_BOUND {
                return Err(command_error("ssh", &"the system in memory never answered"));
            }
            thread::sleep(ATTEMPT_PAUSE);
        }
        self.try_run(address, HostKind::Image, "true", Stdio::null())?;
        self.try_check_started_generation(address)?;
        report("system in memory answers", arrival_start);
        Ok(())
    }

    fn try_send_closure(&self, address: &RemoteAddress, closure: &str) -> Result<(), Self::Error> {
        self.try_create_control_directory()?;
        let start = Instant::now();
        let store_paths_file = format!("{closure}/store-paths");
        let store_paths_text = fs::read_to_string(&store_paths_file)
            .map_err(|error| command_error(&store_paths_file, &error))?;
        let relative_paths = store_paths_text
            .lines()
            .chain([closure])
            .map(|path| path.trim_start_matches('/').to_owned());
        let mut archive = Command::new("tar")
            .arg("--create")
            .arg("--directory")
            .arg("/")
            .args(relative_paths)
            .stdout(Stdio::piped())
            .spawn()
            .map_err(|error| command_error("tar", &error))?;
        let mut archive_output = archive
            .stdout
            .take()
            .ok_or_else(|| command_error("tar", &"no output"))?;
        let total_bytes = fs::read_to_string(format!("{closure}/total-nar-size"))
            .ok()
            .and_then(|text| text.trim().parse::<u64>().ok());
        let mut extraction = self
            .session(address, HostKind::Image)
            .arg("tar -x -C /")
            .stdin(Stdio::piped())
            .spawn()
            .map_err(|error| command_error("ssh", &error))?;
        let mut extraction_input = extraction
            .stdin
            .take()
            .ok_or_else(|| command_error("ssh", &"no input"))?;
        try_copy_with_progress(
            &mut archive_output,
            &mut extraction_input,
            total_bytes,
            start,
        )?;
        drop(extraction_input);
        let extraction_status = extraction
            .wait()
            .map_err(|error| command_error("ssh", &error))?;
        let archive_status = archive
            .wait()
            .map_err(|error| command_error("tar", &error))?;
        if !extraction_status.success() {
            return Err(command_error(
                "ssh",
                &format!("tar -x -C /: {extraction_status}"),
            ));
        }
        if !archive_status.success() {
            return Err(command_error("tar", &archive_status));
        }
        report("closure sent", start);
        let registration_file = format!("{closure}/registration");
        let registration = File::open(&registration_file)
            .map_err(|error| command_error(&registration_file, &error))?;
        self.try_run(
            address,
            HostKind::Image,
            "nix-store --load-db",
            Stdio::from(registration),
        )?;
        report("closure registered", start);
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
        let forwardings = match &runtime_directory {
            Some(directory) => try_find_card_forwardings(directory)?,
            None => Vec::new(),
        };
        let agent_access = if forwardings.is_empty() {
            CardAccess::Absent
        } else {
            self.try_create_forwarding_directories(address, &forwardings)?;
            CardAccess::Forwarded
        };
        let remote_command = installation_command(installation, card_access, agent_access);
        let mut session = self.session(address, HostKind::Image);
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
        let status = session
            .arg("-t")
            .arg(&remote_command)
            .stdin(Stdio::inherit())
            .status()
            .map_err(|source| command_error("ssh", &source))?;
        if !status.success() {
            return Err(command_error("ssh", &format!("{remote_command}: {status}")));
        }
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

    fn try_read_sealings(&self, address: &RemoteAddress) -> Result<Vec<Sealing>, Self::Error> {
        self.try_create_control_directory()?;
        let listing_command = format!("[ ! -d {SEALING_DIRECTORY} ] || ls -1 {SEALING_DIRECTORY}");
        let listing = self.try_read_endpoint_output(address, &listing_command)?;
        let names: Vec<String> = String::from_utf8_lossy(&listing)
            .lines()
            .map(str::trim)
            .filter(|name| !name.is_empty())
            .map(str::to_owned)
            .collect();
        if names.is_empty() {
            return Ok(Vec::new());
        }
        let Some(runtime_directory) = env::var_os(RUNTIME_VARIABLE) else {
            return Err(command_error(
                RUNTIME_VARIABLE,
                &"names no directory for the sealings of the endpoint",
            ));
        };
        let directory = PathBuf::from(runtime_directory).join(LOCAL_SEALING_DIRECTORY);
        let directory_name = directory.display().to_string();
        fs::create_dir_all(&directory).map_err(|error| command_error(&directory_name, &error))?;
        let permissions = fs::Permissions::from_mode(PRIVATE_MODE);
        fs::set_permissions(&directory, permissions)
            .map_err(|error| command_error(&directory_name, &error))?;
        let mut sealings = Vec::new();
        for name in names {
            let valid = name.chars().all(|character| {
                character.is_ascii_alphanumeric() || character == '_' || character == '-'
            });
            if !valid {
                return Err(command_error(
                    SEALING_DIRECTORY,
                    &format!("a sealing named {name}"),
                ));
            }
            let reading_command = format!("cat {SEALING_DIRECTORY}/{name}");
            let content = self.try_read_endpoint_output(address, &reading_command)?;
            let path = directory.join(&name);
            let path_name = path.display().to_string();
            fs::write(&path, &content).map_err(|error| command_error(&path_name, &error))?;
            sealings.push(Sealing {
                name,
                document: path_name,
            });
        }
        Ok(sealings)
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
            last_complaint = String::from_utf8_lossy(&output.stderr).into_owned();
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
        let mut child = self
            .session(address, HostKind::Endpoint)
            .arg(UNLOCK_PROGRAM)
            .stdin(Stdio::piped())
            .spawn()
            .map_err(|error| command_error("ssh", &error))?;
        if let Some(mut input) = child.stdin.take() {
            writeln!(input, "{line}").map_err(|error| command_error("ssh", &error))?;
        }
        let status = child.wait().map_err(|error| command_error("ssh", &error))?;
        if !status.success() {
            return Err(command_error("ssh", &format!("{UNLOCK_PROGRAM}: {status}")));
        }
        Ok(())
    }

    fn try_admit_keys(&self, address: &RemoteAddress, keys: &str) -> Result<(), Self::Error> {
        self.try_create_control_directory()?;
        let remote_command = self.source_command(ADMISSION_COMMAND);
        let mut child = self
            .session(address, HostKind::Source)
            .arg(&remote_command)
            .stdin(Stdio::piped())
            .spawn()
            .map_err(|error| command_error("ssh", &error))?;
        if let Some(mut input) = child.stdin.take() {
            writeln!(input, "{keys}").map_err(|error| command_error("ssh", &error))?;
        }
        let status = child.wait().map_err(|error| command_error("ssh", &error))?;
        if !status.success() {
            return Err(command_error("ssh", &format!("{remote_command}: {status}")));
        }
        Ok(())
    }

    fn try_restart(&self, address: &RemoteAddress) -> Result<(), Self::Error> {
        let remote_command = "nohup sh -c 'sleep 1; reboot' < /dev/null > /dev/console 2>&1 &";
        self.try_run(address, HostKind::Image, remote_command, Stdio::null())
    }

    fn try_power_off(&self, address: &RemoteAddress) -> Result<(), Self::Error> {
        let remote_command = "nohup sh -c 'sleep 1; poweroff' < /dev/null > /dev/console 2>&1 &";
        self.try_run(address, HostKind::Image, remote_command, Stdio::null())?;
        let departure_start = Instant::now();
        while Self::host_keys(address).is_some() {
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

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn an_installation_names_its_disks_the_keys_and_the_secrets_it_sent() {
        let installation = RemoteInstallation {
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

        let command = installation_command(&installation, CardAccess::Absent, CardAccess::Absent);

        let expectation = "cymenixos install '/nix/store/a-generation' \
                           --closure '/nix/store/a-closure' \
                           --overwrite 'disk-a' --overwrite 'disk-b' \
                           --passphrase-file /run/cymenixos/deployment/passphrase \
                           --secret '/run/cymenixos/deployment/secret-0:/persist/age/keys.txt'";
        assert_eq!(command, expectation);
    }

    #[test]
    fn an_installation_with_a_card_of_the_client_finds_its_forwarded_socket() {
        let installation = RemoteInstallation {
            generation: "/nix/store/a-generation".to_owned(),
            closure: "/nix/store/a-closure".to_owned(),
            overwrites: Vec::new(),
            key_file: None,
            passphrase: None,
            secrets: Vec::new(),
            copies: Vec::new(),
        };

        let command =
            installation_command(&installation, CardAccess::Forwarded, CardAccess::Forwarded);

        let expectation = "PCSCLITE_CSOCK_NAME=/run/cymenixos/deployment/card.socket \
                           XDG_RUNTIME_DIR=/run/user/0 \
                           cymenixos install '/nix/store/a-generation' \
                           --closure '/nix/store/a-closure'";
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

    #[test]
    fn the_system_in_memory_has_a_file_of_known_hosts_of_its_own() {
        let remote_host = RemoteHost {
            known_hosts_directory: PathBuf::from("/tmp/deployment"),
            card_socket: PathBuf::from("/run/pcscd/pcscd.comm"),
            source_account: ROOT_ACCOUNT.to_owned(),
            source_host: Cell::new(SourceHost::RunningSystem),
        };
        let address = RemoteAddress {
            host: "192.0.2.1".to_owned(),
            port: 2222,
        };

        let file = remote_host.known_hosts_file(&address);

        assert_eq!(file, PathBuf::from("/tmp/deployment/192.0.2.1-2222"));
    }
}
