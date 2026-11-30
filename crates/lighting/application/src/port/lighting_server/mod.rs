use lighting_core_lighting::server_address::ServerAddress;

use crate::port::lighting_connection::LightingConnection;

pub trait LightingServer {
    type Error: core::error::Error;
    type Connection: LightingConnection;

    fn try_connect(&self, address: &ServerAddress) -> Result<Self::Connection, Self::Error>;
}
