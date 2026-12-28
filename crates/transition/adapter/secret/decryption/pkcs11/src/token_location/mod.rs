use core::fmt;
use std::collections::BTreeMap;

const HERE_ARGUMENT: &str = "here";
const MODULE_VARIABLE: &str = "PKCS11_MODULE";
const CLIENT_MODULE_VARIABLE: &str = "PKCS11_CLIENT_MODULE";
const SERVER_VARIABLE: &str = "P11_KIT_SERVER_ADDRESS";
const AGENT_VARIABLE: &str = "CARD_AGENT_SOCKET";

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum TokenLocation {
    Here,
    Machine { name: String },
}

impl From<&str> for TokenLocation {
    fn from(argument: &str) -> Self {
        if argument == HERE_ARGUMENT {
            return Self::Here;
        }
        Self::Machine {
            name: argument.to_owned(),
        }
    }
}

impl fmt::Display for TokenLocation {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Here => write!(formatter, "the card here"),
            Self::Machine { name } => write!(formatter, "the card in {name}"),
        }
    }
}

impl TokenLocation {
    #[must_use]
    pub fn argument(&self) -> &str {
        match self {
            Self::Here => HERE_ARGUMENT,
            Self::Machine { name } => name,
        }
    }

    #[must_use]
    pub fn module_variable(&self) -> &'static str {
        match self {
            Self::Here => MODULE_VARIABLE,
            Self::Machine { .. } => CLIENT_MODULE_VARIABLE,
        }
    }

    #[must_use]
    pub fn agent_socket(&self, runtime_directory: &str) -> String {
        match self {
            Self::Here => format!("{runtime_directory}/gnupg/S.gpg-agent"),
            Self::Machine { name } => {
                format!("{runtime_directory}/gnupg-remote/{name}/S.gpg-agent")
            }
        }
    }

    #[must_use]
    pub fn environment(&self, runtime_directory: &str) -> BTreeMap<&'static str, String> {
        let mut environment = BTreeMap::new();
        if let Self::Machine { name } = self {
            let server = format!("unix:path={runtime_directory}/p11-kit-remote/{name}/pkcs11");
            environment.insert(SERVER_VARIABLE, server);
        }
        environment.insert(AGENT_VARIABLE, self.agent_socket(runtime_directory));
        environment
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_argument_here_is_the_card_plugged_into_this_machine() {
        let argument = "here";

        let location = TokenLocation::from(argument);

        assert_eq!(location, TokenLocation::Here);
    }

    #[test]
    fn any_other_argument_names_the_machine_of_a_forwarded_card() {
        let argument = "nani";

        let location = TokenLocation::from(argument);

        assert_eq!(location.argument(), "nani");
    }

    #[test]
    fn the_card_here_asks_the_agent_of_this_machine_for_its_pin() {
        let location = TokenLocation::Here;

        let environment = location.environment("/run/user/1000");

        let expectation = BTreeMap::from([(
            "CARD_AGENT_SOCKET",
            "/run/user/1000/gnupg/S.gpg-agent".to_owned(),
        )]);
        assert_eq!(environment, expectation);
    }

    #[test]
    fn a_forwarded_card_is_reached_through_its_socket_and_the_agent_of_its_machine() {
        let location = TokenLocation::Machine {
            name: "oro".to_owned(),
        };

        let environment = location.environment("/run/user/1000");

        let expectation = BTreeMap::from([
            (
                "CARD_AGENT_SOCKET",
                "/run/user/1000/gnupg-remote/oro/S.gpg-agent".to_owned(),
            ),
            (
                "P11_KIT_SERVER_ADDRESS",
                "unix:path=/run/user/1000/p11-kit-remote/oro/pkcs11".to_owned(),
            ),
        ]);
        assert_eq!(environment, expectation);
    }

    #[test]
    fn a_forwarded_card_loads_the_client_module_of_p11_kit() {
        let location = TokenLocation::Machine {
            name: "oro".to_owned(),
        };

        let variable = location.module_variable();

        assert_eq!(variable, "PKCS11_CLIENT_MODULE");
    }
}
