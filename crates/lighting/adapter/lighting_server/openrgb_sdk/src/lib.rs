pub mod connection;

mod controller_record;
mod error;
mod mode_record;
mod packet;
mod packet_kind;
mod reader;
mod record_source;
mod writer;
mod zone_record;

use core::time::Duration;
use std::io::Write;
use std::net::TcpStream;

use lighting_application::port::lighting_server;
use lighting_core_lighting::server_address::ServerAddress;

use connection::Connection;
use connection::parts::ConnectionParts;
pub use error::Error;
use packet::Packet;
use packet::parts::PacketParts;
use packet_kind::PacketKind;
use reader::Reader;

const CLIENT_VERSION: u32 = 4;
const CLIENT_NAME: &str = "cymenixos-lighting";
const NEGOTIATION_BOUND: Duration = Duration::from_secs(1);
const RESPONSE_BOUND: Duration = Duration::from_secs(10);

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord, Copy, Default)]
pub struct LightingServer;

impl From<()> for LightingServer {
    fn from((): ()) -> Self {
        Self
    }
}

impl LightingServer {
    fn try_write(stream: &mut TcpStream, packet: &Packet) -> Result<(), Error> {
        let bytes = packet.try_bytes()?;
        stream
            .write_all(&bytes)
            .map_err(|error| Error::Transmission {
                description: error.to_string(),
            })
    }

    fn try_bound(stream: &TcpStream, bound: Duration) -> Result<(), Error> {
        stream
            .set_read_timeout(Some(bound))
            .map_err(|error| Error::Transmission {
                description: error.to_string(),
            })
    }

    fn try_negotiate_version(stream: &mut TcpStream) -> Result<u32, Error> {
        let request = Packet::from(PacketParts {
            device_index: 0,
            code: PacketKind::ProtocolVersion.code(),
            payload: CLIENT_VERSION.to_le_bytes().to_vec(),
        });
        Self::try_write(stream, &request)?;
        match Packet::try_receive(stream) {
            Ok(response) => {
                let mut reader = Reader::from(response.payload());
                let server_version = reader.try_u32()?;
                Ok(server_version.min(CLIENT_VERSION))
            }
            Err(Error::Silence) => Ok(0),
            Err(error) => Err(error),
        }
    }
}

impl lighting_server::LightingServer for LightingServer {
    type Error = Error;
    type Connection = Connection;

    fn try_connect(&self, address: &ServerAddress) -> Result<Self::Connection, Self::Error> {
        let address_text = address.to_string();
        let mut stream =
            TcpStream::connect(address_text.as_str()).map_err(|error| Error::Connection {
                address: address_text.clone(),
                description: error.to_string(),
            })?;
        Self::try_bound(&stream, NEGOTIATION_BOUND)?;
        let version = Self::try_negotiate_version(&mut stream)?;
        Self::try_bound(&stream, RESPONSE_BOUND)?;
        let mut name = CLIENT_NAME.as_bytes().to_vec();
        name.push(0);
        let name_packet = Packet::from(PacketParts {
            device_index: 0,
            code: PacketKind::ClientName.code(),
            payload: name,
        });
        Self::try_write(&mut stream, &name_packet)?;
        let parts = ConnectionParts { stream, version };
        Ok(Connection::from(parts))
    }
}
