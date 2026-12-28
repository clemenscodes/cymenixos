pub mod parts;

use alloc::string::String;
use core::fmt;

use parts::ServerAddressParts;

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Default)]
pub struct ServerAddress {
    host: String,
    port: u16,
}

impl From<ServerAddressParts> for ServerAddress {
    fn from(parts: ServerAddressParts) -> Self {
        let ServerAddressParts { host, port } = parts;
        Self { host, port }
    }
}

impl From<ServerAddress> for ServerAddressParts {
    fn from(server_address: ServerAddress) -> Self {
        let ServerAddress { host, port } = server_address;
        Self { host, port }
    }
}

impl ServerAddress {
    #[must_use]
    pub fn host(&self) -> &str {
        &self.host
    }

    #[must_use]
    pub fn port(&self) -> u16 {
        self.port
    }
}

impl fmt::Display for ServerAddress {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(formatter, "{}:{}", self.host, self.port)
    }
}
