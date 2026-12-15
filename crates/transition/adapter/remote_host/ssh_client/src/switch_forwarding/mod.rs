pub mod parts;

use std::path::Path;
use std::path::PathBuf;

use parts::SwitchForwardingParts;

const AGENT_SOCKET: &str = "gnupg/S.gpg-agent";
const CARD_SOCKET: &str = "p11-kit/pkcs11";
const FORWARDED_AGENT_DIRECTORY: &str = "gnupg-remote";
const FORWARDED_AGENT_SOCKET: &str = "S.gpg-agent";
const FORWARDED_CARD_DIRECTORY: &str = "p11-kit-remote";
const FORWARDED_CARD_SOCKET: &str = "pkcs11";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct SwitchForwarding {
    remote: PathBuf,
    local: PathBuf,
}

impl From<SwitchForwardingParts<'_>> for SwitchForwarding {
    fn from(parts: SwitchForwardingParts<'_>) -> Self {
        let SwitchForwardingParts {
            local,
            machine_name,
        } = parts;
        let remote = if local == Path::new(AGENT_SOCKET) {
            Path::new(FORWARDED_AGENT_DIRECTORY)
                .join(machine_name)
                .join(FORWARDED_AGENT_SOCKET)
        } else if local == Path::new(CARD_SOCKET) {
            Path::new(FORWARDED_CARD_DIRECTORY)
                .join(machine_name)
                .join(FORWARDED_CARD_SOCKET)
        } else {
            local.to_path_buf()
        };
        Self {
            remote,
            local: local.to_path_buf(),
        }
    }
}

impl SwitchForwarding {
    #[must_use]
    pub fn local_candidates(forwarded_machines: &[String], target_host: &str) -> Vec<PathBuf> {
        let mut candidates = vec![PathBuf::from(AGENT_SOCKET), PathBuf::from(CARD_SOCKET)];
        for machine in forwarded_machines {
            if machine == target_host {
                continue;
            }
            candidates.push(
                Path::new(FORWARDED_CARD_DIRECTORY)
                    .join(machine)
                    .join(FORWARDED_CARD_SOCKET),
            );
            candidates.push(
                Path::new(FORWARDED_AGENT_DIRECTORY)
                    .join(machine)
                    .join(FORWARDED_AGENT_SOCKET),
            );
        }
        candidates
    }

    #[must_use]
    pub fn remote_directory(&self) -> PathBuf {
        self.remote
            .parent()
            .map_or_else(PathBuf::new, Path::to_path_buf)
    }

    #[must_use]
    pub fn argument(&self, remote_runtime: &Path, local_runtime: &Path) -> String {
        let remote = remote_runtime.join(&self.remote);
        let local = local_runtime.join(&self.local);
        format!("{}:{}", remote.display(), local.display())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn forwarding(local: &str) -> SwitchForwarding {
        SwitchForwarding::from(SwitchForwardingParts {
            local: Path::new(local),
            machine_name: "amaru",
        })
    }

    #[test]
    fn the_whole_agent_of_the_account_lands_where_the_host_finds_the_agent_of_this_machine() {
        let agent = forwarding("gnupg/S.gpg-agent");

        let argument = agent.argument(Path::new("/run/user/1000"), Path::new("/run/user/1001"));

        assert_eq!(
            argument,
            "/run/user/1000/gnupg-remote/amaru/S.gpg-agent:/run/user/1001/gnupg/S.gpg-agent"
        );
    }

    #[test]
    fn the_card_here_lands_where_the_race_of_the_host_finds_the_card_of_this_machine() {
        let card = forwarding("p11-kit/pkcs11");

        let argument = card.argument(Path::new("/run/user/1000"), Path::new("/run/user/1000"));

        assert_eq!(
            argument,
            "/run/user/1000/p11-kit-remote/amaru/pkcs11:/run/user/1000/p11-kit/pkcs11"
        );
    }

    #[test]
    fn a_card_forwarded_here_from_a_third_machine_travels_on_under_its_own_name() {
        let card = forwarding("p11-kit-remote/nani/pkcs11");

        let argument = card.argument(Path::new("/run/user/1000"), Path::new("/run/user/1000"));

        assert_eq!(
            argument,
            "/run/user/1000/p11-kit-remote/nani/pkcs11:/run/user/1000/p11-kit-remote/nani/pkcs11"
        );
    }

    #[test]
    fn the_directory_of_a_forwarded_socket_is_created_on_the_host_first() {
        let agent = forwarding("gnupg/S.gpg-agent");

        let directory = agent.remote_directory();

        assert_eq!(directory, PathBuf::from("gnupg-remote/amaru"));
    }

    #[test]
    fn every_socket_of_the_account_and_of_every_other_forwarding_machine_is_a_candidate() {
        let machines = vec!["nani".to_owned(), "oro".to_owned()];

        let candidates = SwitchForwarding::local_candidates(&machines, "oro");

        assert_eq!(
            candidates,
            vec![
                PathBuf::from("gnupg/S.gpg-agent"),
                PathBuf::from("p11-kit/pkcs11"),
                PathBuf::from("p11-kit-remote/nani/pkcs11"),
                PathBuf::from("gnupg-remote/nani/S.gpg-agent"),
            ]
        );
    }
}
