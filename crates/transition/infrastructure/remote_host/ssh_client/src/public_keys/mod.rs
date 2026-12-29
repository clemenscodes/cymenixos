use std::collections::BTreeSet;

const KEY_TYPE: &str = "ssh-ed25519";

fn maybe_public_key(line: &str) -> Option<&str> {
    let mut words = line.split_whitespace();
    words.find(|word| *word == KEY_TYPE)?;
    words.next()
}

#[must_use]
pub fn same_host(known_hosts: &str, scanned_keys: &str) -> bool {
    let known_keys: BTreeSet<&str> = known_hosts.lines().filter_map(maybe_public_key).collect();
    scanned_keys
        .lines()
        .filter_map(maybe_public_key)
        .any(|key| known_keys.contains(key))
}

#[cfg(test)]
mod tests {
    use super::*;

    const KNOWN_HOSTS: &str = "oro.local ssh-ed25519 AAAAimage deployment\n";

    #[test]
    fn a_host_with_the_key_of_the_known_hosts_is_the_same_under_another_name() {
        assert!(same_host(KNOWN_HOSTS, "10.0.2.100 ssh-ed25519 AAAAimage"));
    }

    #[test]
    fn a_host_with_another_key_is_another_host() {
        assert!(!same_host(
            KNOWN_HOSTS,
            "10.0.2.100 ssh-ed25519 AAAAendpoint"
        ));
    }

    #[test]
    fn a_text_without_a_key_names_no_host() {
        assert!(!same_host("", ""));
    }
}
