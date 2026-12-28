const RETAINED_KEYS: [&str; 12] = [
    "hostname",
    "hostkeyalias",
    "addressfamily",
    "identityfile",
    "identitiesonly",
    "identityagent",
    "certificatefile",
    "proxyjump",
    "proxycommand",
    "userknownhostsfile",
    "globalknownhostsfile",
    "stricthostkeychecking",
];

const FILE_KEYS: [&str; 2] = ["identityfile", "certificatefile"];

#[must_use]
pub fn host_settings(configuration: &str, file_presence: &dyn Fn(&str) -> bool) -> Vec<String> {
    let mut settings = vec!["-F".to_owned(), "none".to_owned()];
    for line in configuration.lines() {
        let Some((key, value)) = line.split_once(' ') else {
            continue;
        };
        let value = value.trim();
        if !RETAINED_KEYS.contains(&key) || value.is_empty() || value == "none" {
            continue;
        }
        if FILE_KEYS.contains(&key) && !file_presence(value) {
            continue;
        }
        settings.push("-o".to_owned());
        settings.push(format!("{key}={value}"));
    }
    settings
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_session_retains_where_the_host_is_and_its_keys_but_no_forwarding_of_the_account() {
        let configuration = "user clemens\nhostname 192.168.178.250\nport 22\n\
                             hostkeyalias oro\nidentitiesonly yes\n\
                             identityfile /home/clemens/.ssh/id_ed25519\n\
                             identityfile ~/.ssh/id_rsa\n\
                             remoteforward /run/user/1000/gnupg-remote/amaru/S.gpg-agent \
                             /run/user/1000/gnupg/S.gpg-agent\nexitonforwardfailure no\n\
                             proxycommand none\nglobalknownhostsfile /etc/ssh/ssh_known_hosts\n\
                             stricthostkeychecking accept-new\n";

        let settings = host_settings(configuration, &|path| path.ends_with("id_ed25519"));

        assert_eq!(
            settings,
            [
                "-F",
                "none",
                "-o",
                "hostname=192.168.178.250",
                "-o",
                "hostkeyalias=oro",
                "-o",
                "identitiesonly=yes",
                "-o",
                "identityfile=/home/clemens/.ssh/id_ed25519",
                "-o",
                "globalknownhostsfile=/etc/ssh/ssh_known_hosts",
                "-o",
                "stricthostkeychecking=accept-new",
            ]
            .map(str::to_owned)
            .to_vec()
        );
    }
}
