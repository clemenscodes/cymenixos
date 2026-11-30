pub mod parts;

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
