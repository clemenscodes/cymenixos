use transition_application::port::remote_host::RemoteAddress;

use crate::address_family::AddressFamily;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct ResolvedHost {
    pub host: String,
    pub port: u16,
    pub family: AddressFamily,
}

impl ResolvedHost {
    #[must_use]
    pub fn from_configuration(configuration: &str, stated: &RemoteAddress) -> Self {
        let mut host = stated.host.clone();
        let mut port = stated.port;
        let mut family = AddressFamily::Any;
        for line in configuration.lines() {
            match line.split_once(' ') {
                Some(("hostname", value)) if !value.trim().is_empty() => {
                    value.trim().clone_into(&mut host);
                }
                Some(("port", value)) => {
                    if let Ok(stated_port) = value.trim().parse::<u16>() {
                        port = stated_port;
                    }
                }
                Some(("addressfamily", value)) => family = AddressFamily::from(value.trim()),
                Some(_) | None => {}
            }
        }
        Self { host, port, family }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn an_alias_of_the_configuration_of_ssh_resolves_to_its_host_name_port_and_family() {
        let configuration = "user clemens\nhostname 192.168.178.250\nport 2222\n\
                             addressfamily inet\nhostkeyalias oro\n";
        let stated = RemoteAddress {
            host: "oro".to_owned(),
            port: 22,
        };

        let resolved = ResolvedHost::from_configuration(configuration, &stated);

        assert_eq!(
            resolved,
            ResolvedHost {
                host: "192.168.178.250".to_owned(),
                port: 2222,
                family: AddressFamily::Version4,
            }
        );
    }

    #[test]
    fn a_configuration_without_a_host_name_retains_the_stated_address_and_any_family() {
        let stated = RemoteAddress {
            host: "oro.local".to_owned(),
            port: 22,
        };

        let resolved = ResolvedHost::from_configuration("user root\n", &stated);

        assert_eq!(
            resolved,
            ResolvedHost {
                host: "oro.local".to_owned(),
                port: 22,
                family: AddressFamily::Any,
            }
        );
    }
}
