mod error;

use std::env;
use std::fs;
use std::fs::File;
use std::path::PathBuf;
use std::process::Command;
use std::process::Stdio;
use std::thread;
use std::time::Duration;
use std::time::Instant;

use transition_application::port::remote_host;
use transition_application::port::remote_host::RemoteAddress;
use transition_application::port::remote_host::RemoteInstallation;

pub use error::Error;
use error::parts::ErrorParts;

const DEPLOYMENT_DIRECTORY: &str = "/run/cymenixos/deployment";
const DEPARTURE_BOUND: Duration = Duration::from_secs(120);
const ARRIVAL_BOUND: Duration = Duration::from_secs(600);
const ATTEMPT_PAUSE: Duration = Duration::from_secs(2);

#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
enum HostKind {
    Source,
    Image,
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct RemoteHost {
    known_hosts_directory: PathBuf,
}

impl Default for RemoteHost {
    fn default() -> Self {
        let known_hosts_directory = env::temp_dir().join("cymenixos").join("deployment");
        Self {
            known_hosts_directory,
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

fn report(event: &str, start: Instant) {
    let seconds = start.elapsed().as_secs();
    eprintln!("cymenixos: deployment: {event} ({seconds}s)");
}

fn quoted_word(word: &str) -> String {
    format!("'{}'", word.replace('\'', "'\\''"))
}

fn installation_command(installation: &RemoteInstallation) -> String {
    let mut words = vec![
        "cymenixos".to_owned(),
        "install".to_owned(),
        quoted_word(&installation.generation),
        "--closure".to_owned(),
        quoted_word(&installation.closure),
    ];
    for serial in &installation.overwrites {
        words.push("--overwrite".to_owned());
        words.push(quoted_word(serial));
    }
    if installation.key_file.is_some() {
        words.push("--key-file".to_owned());
        words.push(format!("{DEPLOYMENT_DIRECTORY}/key"));
    }
    if installation.passphrase_file.is_some() {
        words.push("--passphrase-file".to_owned());
        words.push(format!("{DEPLOYMENT_DIRECTORY}/passphrase"));
    }
    words.join(" ")
}

fn start_command() -> String {
    let directory = DEPLOYMENT_DIRECTORY;
    format!(
        "\"{directory}/kexec\" --load \"{directory}/kernel\" --initrd=\"{directory}/initrd\" \
         --command-line=\"$(cat \"{directory}/parameters\")\" && \
         nohup sh -c 'sleep 1; \"{directory}/kexec\" --exec' \
         < /dev/null > /dev/console 2>&1 &"
    )
}

impl RemoteHost {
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
        if kind == HostKind::Image {
            let known_hosts = self.known_hosts_file(address);
            command
                .arg("-o")
                .arg(format!("UserKnownHostsFile={}", known_hosts.display()))
                .args(["-o", "StrictHostKeyChecking=accept-new"]);
        }
        command.arg(format!("root@{}", address.host));
        command
    }

    fn try_run(
        &self,
        address: &RemoteAddress,
        kind: HostKind,
        remote_command: &str,
        input: Stdio,
    ) -> Result<(), Error> {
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

    fn reachability(&self, address: &RemoteAddress, kind: HostKind) -> bool {
        self.session(address, kind)
            .arg("true")
            .stdin(Stdio::null())
            .status()
            .is_ok_and(|status| status.success())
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
}

impl remote_host::RemoteHost for RemoteHost {
    type Error = Error;

    fn try_send_image(&self, address: &RemoteAddress, image: &str) -> Result<(), Self::Error> {
        let start = Instant::now();
        let file = File::open(image).map_err(|error| command_error(image, &error))?;
        let remote_command =
            format!("mkdir -p {DEPLOYMENT_DIRECTORY} && tar -x -C {DEPLOYMENT_DIRECTORY}");
        self.try_run(
            address,
            HostKind::Source,
            &remote_command,
            Stdio::from(file),
        )?;
        report("image sent", start);
        Ok(())
    }

    fn try_start_image(&self, address: &RemoteAddress) -> Result<(), Self::Error> {
        let known_hosts = self.known_hosts_file(address);
        fs::create_dir_all(&self.known_hosts_directory).map_err(|error| {
            command_error(&self.known_hosts_directory.display().to_string(), &error)
        })?;
        if known_hosts.exists() {
            fs::remove_file(&known_hosts)
                .map_err(|error| command_error(&known_hosts.display().to_string(), &error))?;
        }
        self.try_run(address, HostKind::Source, &start_command(), Stdio::null())?;
        eprintln!("cymenixos: deployment: image loaded, kexec follows");
        Ok(())
    }

    fn try_await_image(&self, address: &RemoteAddress) -> Result<(), Self::Error> {
        let departure_start = Instant::now();
        while self.reachability(address, HostKind::Source) {
            if departure_start.elapsed() > DEPARTURE_BOUND {
                return Err(command_error("ssh", &"the running system never stopped"));
            }
            thread::sleep(ATTEMPT_PAUSE);
        }
        report("running system stopped", departure_start);
        let arrival_start = Instant::now();
        while !self.reachability(address, HostKind::Image) {
            if arrival_start.elapsed() > ARRIVAL_BOUND {
                return Err(command_error("ssh", &"the system in memory never answered"));
            }
            thread::sleep(ATTEMPT_PAUSE);
        }
        report("system in memory answers", arrival_start);
        Ok(())
    }

    fn try_send_closure(&self, address: &RemoteAddress, closure: &str) -> Result<(), Self::Error> {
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
        let archive_output = archive
            .stdout
            .take()
            .ok_or_else(|| command_error("tar", &"no output"))?;
        let transfer = self.try_run(
            address,
            HostKind::Image,
            "tar -x -C /",
            Stdio::from(archive_output),
        );
        let archive_status = archive
            .wait()
            .map_err(|error| command_error("tar", &error))?;
        transfer?;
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

    fn try_install(
        &self,
        address: &RemoteAddress,
        installation: &RemoteInstallation,
    ) -> Result<(), Self::Error> {
        if let Some(key_file) = &installation.key_file {
            self.try_send_file(address, key_file, "key")?;
        }
        if let Some(passphrase_file) = &installation.passphrase_file {
            self.try_send_file(address, passphrase_file, "passphrase")?;
        }
        let start = Instant::now();
        let remote_command = installation_command(installation);
        let status = self
            .session(address, HostKind::Image)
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

    fn try_restart(&self, address: &RemoteAddress) -> Result<(), Self::Error> {
        let remote_command = "nohup sh -c 'sleep 1; reboot' < /dev/null > /dev/console 2>&1 &";
        self.try_run(address, HostKind::Image, remote_command, Stdio::null())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn an_installation_names_its_disks_and_the_keys_it_sent() {
        let installation = RemoteInstallation {
            generation: "/nix/store/a-generation".to_owned(),
            closure: "/nix/store/a-closure".to_owned(),
            overwrites: vec!["disk-a".to_owned(), "disk-b".to_owned()],
            key_file: None,
            passphrase_file: Some("/home/owner/passphrase".to_owned()),
        };

        let command = installation_command(&installation);

        let expectation = "cymenixos install '/nix/store/a-generation' \
                           --closure '/nix/store/a-closure' \
                           --overwrite 'disk-a' --overwrite 'disk-b' \
                           --passphrase-file /run/cymenixos/deployment/passphrase";
        assert_eq!(command, expectation);
    }

    #[test]
    fn a_word_with_a_quote_stays_one_word() {
        assert_eq!(quoted_word("it's"), "'it'\\''s'");
    }

    #[test]
    fn the_system_in_memory_has_a_file_of_known_hosts_of_its_own() {
        let remote_host = RemoteHost {
            known_hosts_directory: PathBuf::from("/tmp/deployment"),
        };
        let address = RemoteAddress {
            host: "192.0.2.1".to_owned(),
            port: 2222,
        };

        let file = remote_host.known_hosts_file(&address);

        assert_eq!(file, PathBuf::from("/tmp/deployment/192.0.2.1-2222"));
    }
}
