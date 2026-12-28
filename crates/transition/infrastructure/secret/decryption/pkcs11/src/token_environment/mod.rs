use std::collections::BTreeMap;

use transition_application::port::secret::decryption::token_location::TokenLocation;

const MODULE_VARIABLE: &str = "PKCS11_MODULE";
const CLIENT_MODULE_VARIABLE: &str = "PKCS11_CLIENT_MODULE";
const SERVER_VARIABLE: &str = "P11_KIT_SERVER_ADDRESS";
const AGENT_VARIABLE: &str = "CARD_AGENT_SOCKET";

#[must_use]
pub const fn module_variable(location: &TokenLocation) -> &'static str {
    match location {
        TokenLocation::Here => MODULE_VARIABLE,
        TokenLocation::Machine { .. } => CLIENT_MODULE_VARIABLE,
    }
}

#[must_use]
pub fn agent_socket(location: &TokenLocation, runtime_directory: &str) -> String {
    match location {
        TokenLocation::Here => format!("{runtime_directory}/gnupg/S.gpg-agent"),
        TokenLocation::Machine { name } => {
            format!("{runtime_directory}/gnupg-remote/{name}/S.gpg-agent")
        }
    }
}

#[must_use]
pub fn location_environment(
    location: &TokenLocation,
    runtime_directory: &str,
) -> BTreeMap<&'static str, String> {
    let mut environment = BTreeMap::new();
    if let TokenLocation::Machine { name } = location {
        let server = format!("unix:path={runtime_directory}/p11-kit-remote/{name}/pkcs11");
        environment.insert(SERVER_VARIABLE, server);
    }
    environment.insert(AGENT_VARIABLE, agent_socket(location, runtime_directory));
    environment
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_card_here_asks_the_agent_of_this_machine_for_its_pin() {
        let location = TokenLocation::Here;

        let environment = location_environment(&location, "/run/user/1000");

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

        let environment = location_environment(&location, "/run/user/1000");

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

        let variable = module_variable(&location);

        assert_eq!(variable, "PKCS11_CLIENT_MODULE");
    }
}
