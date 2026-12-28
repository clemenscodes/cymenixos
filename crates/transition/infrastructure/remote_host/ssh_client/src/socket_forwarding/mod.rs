use std::path::Path;
use std::path::PathBuf;

pub const CARD_RUNTIME_DIRECTORY: &str = "/run/user/0";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SocketForwarding {
    remote: String,
    local: PathBuf,
}

impl From<&Path> for SocketForwarding {
    fn from(relative: &Path) -> Self {
        Self {
            remote: format!("{CARD_RUNTIME_DIRECTORY}/{}", relative.display()),
            local: relative.to_path_buf(),
        }
    }
}

impl SocketForwarding {
    #[must_use]
    pub fn remote(&self) -> &str {
        &self.remote
    }

    #[must_use]
    pub fn remote_directory(&self) -> &str {
        self.remote
            .rsplit_once('/')
            .map_or(self.remote.as_str(), |(directory, _)| directory)
    }

    #[must_use]
    pub fn machine_presence(&self, machine: &str) -> bool {
        self.local
            .iter()
            .nth(1)
            .is_some_and(|component| component == machine)
    }

    #[must_use]
    pub fn argument(&self, runtime_directory: &Path) -> String {
        let local = runtime_directory.join(&self.local);
        format!("{}:{}", self.remote, local.display())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_forwarded_card_lands_at_its_path_below_the_runtime_directory_of_root() {
        let relative = Path::new("p11-kit-remote/oro/pkcs11");

        let forwarding = SocketForwarding::from(relative);

        assert_eq!(
            forwarding.argument(Path::new("/run/user/1000")),
            "/run/user/0/p11-kit-remote/oro/pkcs11:/run/user/1000/p11-kit-remote/oro/pkcs11"
        );
    }

    #[test]
    fn a_forwarded_socket_names_the_machine_of_its_card() {
        let forwarding = SocketForwarding::from(Path::new("p11-kit-remote/oro/pkcs11"));

        assert!(forwarding.machine_presence("oro"));
        assert!(!forwarding.machine_presence("amaru"));
    }

    #[test]
    fn the_directory_of_a_forwarded_socket_exists_before_the_session_binds_it() {
        let relative = Path::new("gnupg-remote/oro/S.gpg-agent");

        let forwarding = SocketForwarding::from(relative);

        assert_eq!(
            forwarding.remote_directory(),
            "/run/user/0/gnupg-remote/oro"
        );
    }
}
