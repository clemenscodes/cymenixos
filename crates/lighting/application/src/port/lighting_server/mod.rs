use crate::port::lighting_connection::LightingConnection;
use crate::server_address::ServerAddress;

pub trait LightingServer {
    type Error: core::error::Error;
    type Connection: LightingConnection;

    fn try_connect(&self, address: &ServerAddress) -> Result<Self::Connection, Self::Error>;
}
